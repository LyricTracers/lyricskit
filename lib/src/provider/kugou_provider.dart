import 'dart:convert';
import 'dart:typed_data';
import 'package:archive_gbk/archive.dart';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import 'lyrics_provider_selection.dart';
import '../cache/cache_manager.dart';

class KugouProvider implements LyricsProvider {
  static const String _searchBaseUrl = 'http://lyrics.kugou.com/search';
  static const String _lyricsBaseUrl = 'http://lyrics.kugou.com/download';
  static const String _sourceName = '酷狗音乐V1';
  static Set<String> _cacheIds = {};

  static const List<int> _decodeKey = [
    64,
    71,
    97,
    119,
    94,
    50,
    116,
    71,
    81,
    54,
    49,
    45,
    206,
    210,
    110,
    105
  ];
  static const List<int> _flagKey = [107, 114, 99, 49];

  final HttpClientWrapper httpClient;

  KugouProvider({required this.httpClient});

  @override
  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    final searchResults = await _search(request);
    if (searchResults.isEmpty) return [];
    _cacheIds.clear();
    final lyricsList = <Lyrics>[];
    for (final result in searchResults) {
      var cacheId = '${result['id']}';
      if (_cacheIds.contains(cacheId)) continue;
      _cacheIds.add(cacheId);
      final lyrics = await _fetchLyrics(result, searchTerm: request.searchTerm);
      if (lyrics != null) {
        lyricsList.add(lyrics);
      }
    }

    return lyricsList;
  }

  Future<List<Map<String, dynamic>>> _search(
    LyricsSearchRequest request,
  ) async {
    final params = _buildSearchParams(request);
    final headers = _buildRequestHeaders();

    try {
      final response = await httpClient.get(
        _searchBaseUrl,
        query: params,
        headers: headers,
      );

      if (response.statusCode != 200) {
        return [];
      }
      return _parseSearchResponse(response.body);
    } catch (e) {
      return [];
    }
  }

  Map<String, String> _buildSearchParams(LyricsSearchRequest request) {
    return {
      'keyword': request.searchTerm.searchKeyword,
      'duration': (request.duration * 1000).toInt().toString(),
      'client': 'pc',
      'ver': '1',
      'man': 'yes',
    };
  }

  HttpHeaders _buildRequestHeaders() {
    return HttpHeaders.rawMap({
      'User-Agent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.4 Safari/605.1.15',
    });
  }

  List<Map<String, dynamic>> _parseSearchResponse(String responseBody) {
    try {
      final data = jsonDecode(responseBody);
      if (data['candidates'] == null) {
        return [];
      }
      return List<Map<String, dynamic>>.from(data['candidates']);
    } catch (e) {
      return [];
    }
  }

  Future<Lyrics?> _fetchLyrics(Map<String, dynamic> result,
      {required SearchTerm searchTerm}) async {
    final id = result['id']?.toString() ?? '';
    final title = result['song']?.toString() ?? searchTerm.title ?? '';
    final artist = result['singer']?.toString() ?? searchTerm.artist ?? '';

    if (id.isEmpty) {
      return null;
    }

    final cacheKey = '${LyricsProviderType.kugou.name}:$title:$artist:$id';
    final group =
        searchTerm.toString().isNotEmpty ? searchTerm.toString() : cacheKey;
    final cachedData =
        await CacheManager.instance.cache.get(cacheKey, group: group);

    if (cachedData != null) {
      try {
        final lyrics = Lyrics.fromJson(cachedData);
        return lyrics;
      } catch (e) {
        print('parse cached lyrics error: $e');
        await CacheManager.instance.cache.delete(cacheKey);
      }
    }

    final params = <String, String>{
      'id': id,
      'accesskey': result['accesskey']?.toString() ?? '',
      'fmt': 'krc',
      'charset': 'utf8',
      'client': 'pc',
      'ver': '1',
    };

    final headers = _buildRequestHeaders();

    try {
      final response = await httpClient.get(
        _lyricsBaseUrl,
        query: params,
        headers: headers,
      );

      if (response.statusCode != 200) {
        return null;
      }

      final lyrics = _parseLyricsResponse(response.body, result);

      if (lyrics != null) {
        lyrics.cacheKey = cacheKey;
        await CacheManager.instance.cache.set(
          cacheKey,
          lyrics.toJson(),
          group: group,
          permanent: true,
        );
      }

      return lyrics;
    } catch (e) {
      return null;
    }
  }

  Lyrics? _parseLyricsResponse(
      String responseBody, Map<String, dynamic> searchResult) {
    try {
      final data = jsonDecode(responseBody);

      if (data['content'] == null) return null;

      final krcContent = data['content'] as String;
      if (krcContent.isEmpty) return null;

      final decryptedContent = _decryptKugouKrc(krcContent);
      if (decryptedContent == null) return null;

      final lyrics = Lyrics.fromKuGouString(decryptedContent!);
      if (lyrics == null) return null;

      lyrics.idTags[IDTagKey('title')] = searchResult['song']?.toString() ?? '';
      lyrics.idTags[IDTagKey('artist')] =
          searchResult['singer']?.toString() ?? '';
      lyrics.idTags[IDTagKey('source')] = _sourceName;

      final metadataData = <Key, Object>{};
      final duration = searchResult['duration']?.toString();
      if (duration != null) {
        final durationValue = double.tryParse(duration) ?? 0.0;
        metadataData[Key.length] = durationValue / 1000.0;
      }

      final id = searchResult['id']?.toString();
      final accesskey = searchResult['accesskey']?.toString();
      if (id != null && accesskey != null) {
        metadataData[Key.serviceToken] = '$id,$accesskey';
      }

      if (metadataData.isNotEmpty) {
        lyrics.metadata = lyrics.metadata.copyWith(metadataData);
      }

      return lyrics;
    } catch (e) {
      return null;
    }
  }

  String? _decryptKugouKrc(String data) {
    try {
      final krcBytes = base64Decode(data);
      if (!_startsWithFlag(krcBytes)) {
        return null;
      }

      final encryptedData = krcBytes.sublist(4);
      final decryptedBytes = <int>[];
      for (int i = 0; i < encryptedData.length; i++) {
        final decryptedByte =
            encryptedData[i] ^ _decodeKey[i % _decodeKey.length];
        decryptedBytes.add(decryptedByte);
      }

      final decryptedUint8List = Uint8List.fromList(decryptedBytes);
      final decompressedBytes = GZipDecoder().decodeBytes(decryptedUint8List);

      return utf8.decode(decompressedBytes);
    } catch (e) {
      return null;
    }
  }

  bool _startsWithFlag(List<int> bytes) {
    if (bytes.length < 4) return false;
    for (int i = 0; i < 4; i++) {
      if (bytes[i] != _flagKey[i]) return false;
    }
    return true;
  }
}

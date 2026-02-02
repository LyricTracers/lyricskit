import 'dart:convert';
import 'dart:typed_data';
import 'package:crypto/crypto.dart';
import 'package:convert/convert.dart';
import 'package:archive_gbk/archive.dart';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import 'lyrics_provider_selection.dart';
import '../cache/cache_manager.dart';

class KugouProviderV2 implements LyricsProvider {
  static const String _sourceName = '酷狗音乐V2';
  static const String _searchBaseUrl =
      'http://complexsearch.kugou.com/v2/search/song';
  static const String _lyricsSearchBaseUrl =
      'https://lyrics.kugou.com/v1/search';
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
  String? _dfid;

  KugouProviderV2({required this.httpClient});

  @override
  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    await _initDfid();

    final searchResults = await _search(request);
    if (searchResults.isEmpty) return [];
    _cacheIds.clear();
    final lyricsList = <Lyrics>[];
    for (final result in searchResults) {
      var cacheId = '${result['ID']}';
      if (_cacheIds.contains(cacheId)) continue;
      _cacheIds.add(cacheId);
      final lyrics = await _fetchLyrics(result, searchTerm: request.searchTerm);
      if (lyrics != null) {
        lyricsList.add(lyrics);
      }
    }

    return lyricsList;
  }

  Future<void> _initDfid() async {
    if (_dfid == null) {
      _dfid = await _fetchDfid();
    }
  }

  Future<String> _fetchDfid() async {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final mid = _md5('$timestamp');
    final params = {
      'appid': '1014',
      'platid': '4',
      'mid': mid,
    };

    final sortedValues = params.values
        .where((v) => v != '')
        .map((v) => v.toString())
        .toList()
      ..sort();

    _md5('1014${sortedValues.join()}1014');

    final headers = _buildRequestHeaders('init');

    try {
      final response = await httpClient.post(
        'https://userservice.kugou.com/risk/v1/r_register_dev',
        query: params,
        headers: headers,
      );
      if (response.statusCode != 200) {
        return '-';
      }

      final responseData = jsonDecode(response.body);
      final dfid = responseData['data'];
      if (dfid is String) {
        return dfid;
      }
      return '-';
    } catch (e) {
      return '-';
    }
  }

  String _md5(String input) {
    final digest = md5.convert(utf8.encode(input));
    return hex.encode(digest.bytes);
  }

  String _generateSignature(Map<String, dynamic> params, String? data) {
    final sortedParams = params.entries.toList()
      ..sort((a, b) => a.key.compareTo(b.key));

    final paramStr = sortedParams.map((e) {
      final value = e.value;
      if (value is Map) {
        return '${e.key}=${jsonEncode(value)}';
      }
      return '${e.key}=$value';
    }).join('');

    final signatureInput =
        'LnT6xpN3khm36zse0QzvmgTZ3waWdRSA$paramStr${data ?? ''}LnT6xpN3khm36zse0QzvmgTZ3waWdRSA';
    return _md5(signatureInput);
  }

  Future<List<Map<String, dynamic>>> _search(
    LyricsSearchRequest request,
  ) async {
    await _initDfid();

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final mid = _md5('$timestamp');

    final baseParams = {
      'sorttype': '0',
      'keyword': request.searchTerm.searchKeyword,
      'pagesize': '20',
      'page': '1',
    };

    final paramsForSignature = {
      'userid': '0',
      'appid': '3116',
      'token': '',
      'clienttime': ((timestamp / 1000).toInt()).toString(),
      'iscorrection': '1',
      'uuid': '-',
      'mid': mid,
      'dfid': '-',
      'clientver': '11070',
      'platform': 'AndroidFilter',
      ...baseParams.map((key, value) => MapEntry(key, value.toString())),
    };

    final signature = _generateSignature(paramsForSignature, null);

    final params = {
      ...paramsForSignature,
      'signature': signature,
    };

    final headersWithRouter = HttpHeaders.rawMap({
      'User-Agent': 'Android14-1070-11070-201-0-search-wifi',
      'Connection': 'Keep-Alive',
      'Accept-Encoding': 'gzip, deflate',
      'KG-Rec': '1',
      'KG-RC': '1',
      'KG-CLIENTTIMEMS': timestamp.toString(),
      'mid': mid,
      'x-router': 'complexsearch.kugou.com',
    });

    try {
      final response = await httpClient.get(
        _searchBaseUrl,
        query: params,
        headers: headersWithRouter,
      );

      if (response.statusCode != 200) {
        return [];
      }
      return _parseSearchResponse(response.body);
    } catch (e) {
      return [];
    }
  }

  List<Map<String, dynamic>> _parseSearchResponse(String responseBody) {
    try {
      final data = jsonDecode(responseBody);
      if (data['data'] == null || data['data']['lists'] == null) {
        return [];
      }
      return List<Map<String, dynamic>>.from(data['data']['lists']);
    } catch (e) {
      return [];
    }
  }

  Future<Lyrics?> _fetchLyrics(Map<String, dynamic> result,
      {required SearchTerm searchTerm}) async {
    await _initDfid();

    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final mid = _md5('$timestamp');

    final singers = result['Singers'] as List?;
    final singerNames = singers
            ?.map((s) => s['name'] as String?)
            .where((name) => name != null && name.isNotEmpty)
            .map((name) => name!)
            .toList() ??
        [];

    final baseParams = {
      'album_audio_id': result['ID']?.toString() ?? '',
      'duration': ((result['Duration'] as int) * 1000).toString(),
      'hash': result['FileHash']?.toString() ?? '',
      'keyword': '${singerNames.join('、')} - ${result['SongName'] ?? ''}',
      'lrctxt': '1',
      'man': 'no',
    };

    final paramsForSignature = {
      'appid': '3116',
      'clientver': '11070',
      ...baseParams,
    };

    final signature = _generateSignature(paramsForSignature, null);

    final params = {
      ...paramsForSignature,
      'signature': signature,
    };

    final headers = HttpHeaders.rawMap({
      'User-Agent': 'Android14-1070-11070-201-0-lyric-wifi',
      'Connection': 'Keep-Alive',
      'Accept-Encoding': 'gzip, deflate',
      'KG-Rec': '1',
      'KG-RC': '1',
      'KG-CLIENTTIMEMS': timestamp.toString(),
      'mid': mid,
    });

    try {
      final response = await httpClient.get(
        _lyricsSearchBaseUrl,
        query: params,
        headers: headers,
      );

      if (response.statusCode != 200) {
        return null;
      }

      return await _parseLyricsListResponse(response.body, result,
          searchTerm: searchTerm);
    } catch (e) {
      return null;
    }
  }

  Future<Lyrics?> _parseLyricsListResponse(
      String responseBody, Map<String, dynamic> searchResult,
      {required SearchTerm searchTerm}) async {
    try {
      final data = jsonDecode(responseBody);

      if (data['candidates'] == null) return null;

      final candidates = data['candidates'] as List;
      if (candidates.isEmpty) return null;

      final candidate = candidates.first;
      final id = candidate['id']?.toString();
      final accesskey = candidate['accesskey']?.toString();

      if (id == null || accesskey == null) return null;

      final title =
          searchResult['SongName']?.toString() ?? searchTerm.title ?? '';
      final singers = searchResult['Singers'] as List?;
      final artist = singers != null && singers.isNotEmpty
          ? singers
              .map((s) => s['name'] as String?)
              .where((n) => n != null)
              .join('、')
          : searchTerm.artist ?? '';

      return await _downloadLyrics(id!, accesskey!, searchResult,
          searchTerm: searchTerm, title: title, artist: artist);
    } catch (e) {
      return null;
    }
  }

  Future<Lyrics?> _downloadLyrics(
      String id, String accesskey, Map<String, dynamic> searchResult,
      {required SearchTerm searchTerm, String? title, String? artist}) async {
    final titleValue =
        title ?? searchResult['SongName']?.toString() ?? searchTerm.title ?? '';
    final singers = searchResult['Singers'] as List?;
    final artistValue = artist ??
        (singers != null && singers.isNotEmpty
            ? singers
                .map((s) => s['name'] as String?)
                .where((n) => n != null)
                .join('、')
            : searchTerm.artist ?? '');
    final cacheKey =
        '${LyricsProviderType.kugouV2.name}:$titleValue:$artistValue:$id';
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
    final params = {
      'accesskey': accesskey,
      'charset': 'utf8',
      'client': 'mobi',
      'fmt': 'krc',
      'id': id,
      'ver': '1',
    };

    final headers = _buildRequestHeaders('lyric');

    try {
      final response = await httpClient.get(
        'http://lyrics.kugou.com/download',
        query: params,
        headers: headers,
      );

      if (response.statusCode != 200) {
        return null;
      }

      final lyrics =
          _parseLyricsDownloadResponse(response.body, searchResult, accesskey);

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

  Lyrics? _parseLyricsDownloadResponse(String responseBody,
      Map<String, dynamic> searchResult, String accesskey) {
    try {
      final data = jsonDecode(responseBody);

      final content = data['content'] as String?;
      if (content == null || content.isEmpty) return null;

      final decryptedContent = _decryptKugouKrc(content);
      if (decryptedContent == null) return null;

      final lyrics = Lyrics.fromKuGouString(decryptedContent);
      if (lyrics == null) return null;

      lyrics.idTags[IDTagKey('title')] =
          searchResult['SongName']?.toString() ?? '';

      final singers = searchResult['Singers'] as List?;
      final singerNames = singers
              ?.map((s) => s['name'] as String?)
              .where((name) => name != null && name.isNotEmpty)
              .map((name) => name!)
              .toList() ??
          [];
      lyrics.idTags[IDTagKey('artist')] = singerNames.join('、');
      lyrics.idTags[IDTagKey('source')] = _sourceName;

      final metadataData = <Key, Object>{};
      final duration = searchResult['Duration'];
      if (duration != null) {
        final durationValue = (duration as int) / 1000.0;
        metadataData[Key.length] = durationValue;
      }

      final id = searchResult['ID']?.toString();
      if (id != null) {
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

  HttpHeaders _buildRequestHeaders(String module) {
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final mid = _md5('$timestamp');

    return HttpHeaders.rawMap({
      'User-Agent': 'Android14-1070-11070-201-0-$module-wifi',
      'Connection': 'Keep-Alive',
      'Accept-Encoding': 'gzip, deflate',
      'KG-Rec': '1',
      'KG-RC': '1',
      'KG-CLIENTTIMEMS': timestamp.toString(),
      'mid': mid,
    });
  }
}

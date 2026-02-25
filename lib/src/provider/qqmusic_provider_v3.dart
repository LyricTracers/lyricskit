import 'dart:convert';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import '../utils/qrc_decryptor.dart';
import 'lyrics_provider_selection.dart';
import '../cache/cache_manager.dart';

class QQMusicProviderV3 implements LyricsProvider {
  static const String _searchBaseUrl =
      'https://c.y.qq.com/soso/fcgi-bin/client_search_cp';
  static const String _lyricsBaseUrl =
      'https://c.y.qq.com/qqmusic/fcgi-bin/lyric_download.fcg';

  static const String _sourceName = 'QQ音乐V3';

  final HttpClientWrapper httpClient;
  final Set<String> _cacheIds = {};

  QQMusicProviderV3({required this.httpClient});

  @override
  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    final searchResults = await _search(request);
    if (searchResults.isEmpty) return [];
    final lyricsList = <Lyrics>[];
    _cacheIds.clear();
    for (final result in searchResults) {
      var cacheId = '${result['songid']}';
      if (_cacheIds.contains(cacheId)) continue;
      _cacheIds.add(cacheId);
      final lyrics = await _fetchLyrics(
        cacheId,
        searchTerm: request.searchTerm,
        result: result,
      );
      if (lyrics != null) {
        lyricsList.add(lyrics);
      }
    }

    return lyricsList;
  }

  void _setLyricsMetadata(Lyrics lyrics, Map<String, dynamic> result) {
    lyrics.idTags[IDTagKey('title')] = result['songname'];

    if (result['singer'] != null && (result['singer'] as List).isNotEmpty) {
      lyrics.idTags[IDTagKey('artist')] =
          (result['singer'] as List).first['name'];
    }

    if (result['albumname'] != null) {
      lyrics.idTags[IDTagKey('album')] = result['albumname'];
    }

    lyrics.idTags[IDTagKey('source')] = _sourceName;

    if (result['interval'] != null) {
      final interval =
          double.tryParse(result['interval']?.toString() ?? '0') ?? 0.0;
      lyrics.idTags[IDTagKey('length')] = interval.toString();
    }

    final metadataUpdates = <Key, Object>{};
    if (result['songmid'] != null) {
      final songmid = result['songmid']?.toString() ?? '';
      metadataUpdates[Key.serviceToken] = songmid;
    }

    if (result['songmid'] != null) {
      final songmid = int.tryParse(result['songmid']!.toString()) ?? 0;
      final artworkURL =
          'http://imgcache.qq.com/music/photo/album/${songmid % 100}/$songmid.jpg';
      metadataUpdates[Key.artworkURL] = artworkURL;
    }

    if (metadataUpdates.isNotEmpty) {
      lyrics.metadata = lyrics.metadata.copyWith(metadataUpdates);
    }

    lyrics.idTags.remove(IDTagKey('qqMusicKana'));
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

      if (response.statusCode != 200) return [];

      return _parseSearchResponse(response.body);
    } catch (e) {
      return [];
    }
  }

  Map<String, String> _buildSearchParams(LyricsSearchRequest request) {
    return {
      'w': request.searchTerm.searchKeyword,
      'format': 'json',
    };
  }

  HttpHeaders _buildRequestHeaders() {
    return HttpHeaders.rawMap({
      'Referer': 'y.qq.com/portal/player.html',
      'User-Agent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.4 Safari/605.1.15',
    });
  }

  List<Map<String, dynamic>> _parseSearchResponse(String responseBody) {
    String jsonBody;

    if (responseBody.startsWith('MusicJsonCallback(') &&
        responseBody.endsWith(')')) {
      jsonBody = responseBody.substring(9, responseBody.length - 1);
    } else {
      jsonBody = responseBody;
    }

    final data = jsonDecode(jsonBody);

    if (data['data'] == null || data['data']['song'] == null) {
      return [];
    }

    return List<Map<String, dynamic>>.from(data['data']['song']['list']);
  }

  Future<Lyrics?> _fetchLyrics(
    String musicid, {
    required SearchTerm searchTerm,
    Map<String, dynamic>? result,
  }) async {
    final title = result?['songname']?.toString() ?? searchTerm.title ?? '';
    final artist = result != null &&
            result['singer'] != null &&
            (result['singer'] as List).isNotEmpty
        ? (result['singer'] as List).first['name']?.toString() ?? ''
        : searchTerm.artist ?? '';
    final cacheKey =
        '${LyricsProviderType.qqMusicV3.name}:$title:$artist:$musicid';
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
      'version': '15',
      'miniversion': '82',
      'lrctype': '4',
      'musicid': musicid,
    };

    final headers = _buildRequestHeaders();
    final response = await httpClient.get(
      _lyricsBaseUrl,
      query: params,
      headers: headers,
    );

    if (response.statusCode != 200) return null;

    final lyrics = await _parseLyricsResponse(response.body);

    if (lyrics != null) {
      if (result != null) {
        _setLyricsMetadata(lyrics, result);
      }
      lyrics.cacheKey = cacheKey;
      await CacheManager.instance.cache.set(
        cacheKey,
        lyrics.toJson(),
        group: group,
        permanent: true,
      );
    }

    return lyrics;
  }

  Future<Lyrics?> _parseLyricsResponse(String responseBody) async {
    final regex = RegExp(r'CDATA\[(\S+)]]');
    final List<String> extracted = regex
        .allMatches(responseBody)
        .map((m) => m.group(1))
        .whereType<String>()
        .toList();

    final String? encryptedOriginal =
        extracted.isNotEmpty ? extracted[0] : null;
    final String? encryptedTranslate =
        extracted.length > 1 ? extracted[1] : null;

    String? qrcDecrypted;
    String? translateDecrypted;

    if (encryptedOriginal != null && encryptedOriginal.isNotEmpty) {
      try {
        qrcDecrypted =
            await qrcDecrypt(encryptedQrc: encryptedOriginal, isLocal: false);
      } catch (e) {
        print('qrcDecrypt original error: $e');
        qrcDecrypted = null;
      }
    }

    if (encryptedTranslate != null && encryptedTranslate.isNotEmpty) {
      try {
        translateDecrypted =
            await qrcDecrypt(encryptedQrc: encryptedTranslate, isLocal: false);
      } catch (e) {
        print('qrcDecrypt translate error: $e');
        translateDecrypted = null;
      }
    }

    if (qrcDecrypted == null || qrcDecrypted.isEmpty) return null;

    return _parseQrcLyrics(qrcDecrypted, translateDecrypted);
  }

  Lyrics? _parseQrcLyrics(String qrcDecrypted, String? translateDecrypted) {
    try {
      final lyricContentRegex = RegExp(r'LyricContent="([^"]*)"');
      final match = lyricContentRegex.firstMatch(qrcDecrypted);
      if (match == null) return null;

      final lyricContent = match.group(1);
      if (lyricContent == null || lyricContent.isEmpty) return null;

      final lyrics = Lyrics.fromQQString(lyricContent);
      if (lyrics == null) return null;

      if (translateDecrypted != null && translateDecrypted.isNotEmpty) {
        try {
          final transLrc = Lyrics.fromString(translateDecrypted);
          if (transLrc != null) {
            lyrics.merge(transLrc);
          }
        } catch (e) {
          print('parse translate error: $e');
        }
      }

      return lyrics;
    } catch (e) {
      print('parse qrc lyrics error: $e');
      return null;
    }
  }
}

import 'dart:convert';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import 'lyrics_provider_selection.dart';
import '../cache/cache_manager.dart';

class QQMusicProviderV1 implements LyricsProvider {
  static const String _searchBaseUrl =
      'https://c.y.qq.com/soso/fcgi-bin/client_search_cp';
  static const String _lyricsBaseUrl =
      'https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg';

  static const String _sourceName = 'QQ音乐V1';
  static Set<String> _cacheIds = {};
  final HttpClientWrapper httpClient;

  QQMusicProviderV1({required this.httpClient});

  @override
  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    final searchResults = await _search(request);
    if (searchResults.isEmpty) return [];
    final lyricsList = <Lyrics>[];
    _cacheIds.clear();
    for (final result in searchResults) {
      var cacheId = result['songmid'] as String;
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
    String songmid, {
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
        '${LyricsProviderType.qqMusicV1.name}:$title:$artist:$songmid';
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
      'songmid': songmid,
      'g_tk': '5381',
      'format': 'json',
    };

    final headers = _buildRequestHeaders();
    final response = await httpClient.get(
      _lyricsBaseUrl,
      query: params,
      headers: headers,
    );

    if (response.statusCode != 200) return null;

    final lyrics = _parseLyricsResponse(response.body);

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

  Lyrics? _parseLyricsResponse(String responseBody) {
    String jsonBody;

    if (responseBody.startsWith('MusicJsonCallback(') &&
        responseBody.endsWith(')')) {
      jsonBody = responseBody.substring(18, responseBody.length - 1);
    } else {
      jsonBody = responseBody;
    }

    final data = jsonDecode(jsonBody);
    String? lyricContent;

    if (data['lyric'] != null) {
      lyricContent = _decodeBase64(data['lyric']);
      lyricContent = _decodeXMLEntities(lyricContent);
    }

    if (lyricContent == null || lyricContent.isEmpty) return null;

    final lyrics = Lyrics.fromString(lyricContent);
    if (lyrics == null) return null;

    if (data['trans'] != null) {
      final transLrcContent = _decodeBase64(data['trans']);
      if (transLrcContent.isNotEmpty) {
        final decodedTrans = _decodeXMLEntities(transLrcContent);
        final transLrc = Lyrics.fromString(decodedTrans);
        if (transLrc != null) {
          lyrics.merge(transLrc);
        }
      }
    }

    return lyrics;
  }

  String _decodeBase64(String encoded) {
    try {
      final decoded = base64Decode(encoded);
      return utf8.decode(decoded);
    } catch (e) {
      return '';
    }
  }

  String _decodeXMLEntities(String input) {
    final xmlEntities = {
      '&quot;': '"',
      '&amp;': '&',
      '&apos;': "'",
      '&lt;': '<',
      '&gt;': '>',
    };

    final result = StringBuffer();
    var position = 0;

    while (position < input.length) {
      final ampIndex = input.indexOf('&', position);
      if (ampIndex == -1) {
        result.write(input.substring(position));
        break;
      }

      result.write(input.substring(position, ampIndex));
      position = ampIndex;

      final semiIndex = input.indexOf(';', position);
      if (semiIndex == -1) {
        result.write(input.substring(position));
        break;
      }

      final entity = input.substring(position, semiIndex + 1);
      position = semiIndex + 1;

      String? decoded;
      if (entity.startsWith('&#x') || entity.startsWith('&#X')) {
        final hexStr = entity.substring(3, entity.length - 1);
        final code = int.tryParse(hexStr, radix: 16);
        if (code != null) {
          decoded = String.fromCharCode(code);
        }
      } else if (entity.startsWith('&#')) {
        final decStr = entity.substring(2, entity.length - 1);
        final code = int.tryParse(decStr, radix: 10);
        if (code != null) {
          decoded = String.fromCharCode(code);
        }
      } else {
        decoded = xmlEntities[entity];
      }

      if (decoded != null) {
        result.write(decoded);
      } else {
        result.write(entity);
      }
    }

    return result.toString();
  }
}

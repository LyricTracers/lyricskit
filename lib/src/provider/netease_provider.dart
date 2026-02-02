import 'dart:convert';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import 'lyrics_provider_selection.dart';
import '../cache/cache_manager.dart';

class NetEaseProvider implements LyricsProvider {
  static const String _searchBaseUrl = 'http://music.163.com/api/search/pc?';
  static const String _lyricsBaseUrl = 'http://music.163.com/api/song/lyric?';
  static const int _defaultSearchOffset = 0;
  static const int _searchTypeSong = 1;
  static const String _sourceName = '网易云音乐';
  static Set<int> _cacheIds = {};

  final HttpClientWrapper httpClient;
  String? _cookie;

  NetEaseProvider({required this.httpClient});

  @override
  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    final searchResults = await _search(request);
    if (searchResults.isEmpty) return [];

    final lyricsList = <Lyrics>[];
    _cacheIds.clear();
    for (final result in searchResults) {
      var cacheId = result['id'] as int;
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
    lyrics.idTags[IDTagKey('title')] = result['name'];

    if (result['artists'] != null && (result['artists'] as List).isNotEmpty) {
      lyrics.idTags[IDTagKey('artist')] =
          (result['artists'] as List).first['name'];
    }

    if (result['album'] != null) {
      lyrics.idTags[IDTagKey('album')] = result['album']['name'];
    }

    lyrics.idTags[IDTagKey('source')] = _sourceName;
  }

  Future<List<Map<String, dynamic>>> _search(
    LyricsSearchRequest request,
  ) async {
    final params = _buildSearchParams(request);
    final headers = _buildRequestHeaders();

    try {
      await _performInitialRequest(headers, params);
      final response = await _performSearchRequest(headers, params);

      if (response.statusCode != 200) return [];

      return _parseSearchResponse(response.body);
    } catch (e) {
      return [];
    }
  }

  Map<String, String> _buildSearchParams(LyricsSearchRequest request) {
    return {
      's': request.searchTerm.searchKeyword,
      'offset': _defaultSearchOffset.toString(),
      'limit': request.limit.toString(),
      'type': _searchTypeSong.toString(),
    };
  }

  HttpHeaders _buildRequestHeaders() {
    return HttpHeaders.rawMap({
      'Referer': 'http://music.163.com/',
      'User-Agent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.4 Safari/605.1.15',
    });
  }

  Future<void> _performInitialRequest(
    HttpHeaders headers,
    Map<String, String> params,
  ) async {
    final response = await httpClient.post(
      _searchBaseUrl,
      query: params,
      headers: headers,
    );

    if (response.statusCode == 200) {
      _extractCookie(response.headerMap);
    }
  }

  void _extractCookie(Map<String, String> headerMap) {
    final setCookie = headerMap['set-cookie'];
    if (setCookie != null) {
      final cookieParts = setCookie.split(';');
      if (cookieParts.isNotEmpty) {
        _cookie = cookieParts.first;
      }
    }
  }

  Future<HttpTextResponse> _performSearchRequest(
    HttpHeaders headers,
    Map<String, String> params,
  ) async {
    if (_cookie != null && _cookie!.isNotEmpty) {
      headers = headers.copyWith(
        name: HttpHeaderName.cookie,
        value: _cookie!,
      );
    }

    return await httpClient.post(
      _searchBaseUrl,
      query: params,
      headers: headers,
    );
  }

  List<Map<String, dynamic>> _parseSearchResponse(String responseBody) {
    final data = jsonDecode(responseBody);

    if (data['result'] == null || data['result']['songs'] == null) {
      return [];
    }

    return List<Map<String, dynamic>>.from(data['result']['songs']);
  }

  Future<Lyrics?> _fetchLyrics(
    int id, {
    required SearchTerm searchTerm,
    Map<String, dynamic>? result,
  }) async {
    final title = result?['name']?.toString() ?? searchTerm.title ?? '';
    final artist = result != null &&
            result['artists'] != null &&
            (result['artists'] as List).isNotEmpty
        ? (result['artists'] as List).first['name']?.toString() ?? ''
        : searchTerm.artist ?? '';
    final cacheKey = '${LyricsProviderType.netEase.name}:$title:$artist:$id';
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
      'id': id.toString(),
      'lv': '1',
      'kv': '1',
      'tv': '-1',
    };

    final headers = _buildLyricsRequestHeaders();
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

  HttpHeaders _buildLyricsRequestHeaders() {
    var headers = HttpHeaders.empty;
    if (_cookie != null && _cookie!.isNotEmpty) {
      headers = headers.copyWith(
        name: HttpHeaderName.cookie,
        value: _cookie!,
      );
    }
    return headers;
  }

  Lyrics? _parseLyricsResponse(String responseBody) {
    final data = jsonDecode(responseBody);
    String? lyricContent;

    if (data['lrc'] != null && data['lrc']['lyric'] != null) {
      lyricContent = _fixTimeTags(data['lrc']['lyric']);
    }

    if (lyricContent == null || lyricContent.isEmpty) {
      if (data['klyric'] != null && data['klyric']['lyric'] != null) {
        lyricContent = data['klyric']['lyric'];
      }
    }

    if (lyricContent == null || lyricContent.isEmpty) return null;

    final kLyricContent = data['klyric']?['lyric'];
    final hasKLyric =
        kLyricContent != null && kLyricContent.toString().isNotEmpty;

    Lyrics? lyrics;
    if (hasKLyric) {
      lyrics = Lyrics.fromString(kLyricContent.toString(), isKLyric: true);
    } else {
      lyrics = Lyrics.fromString(lyricContent!);
    }

    if (lyrics == null) return null;

    if (data['tlyric'] != null && data['tlyric']['lyric'] != null) {
      final transLrcContent = data['tlyric']['lyric'];
      final transLrc = Lyrics.fromString(transLrcContent);
      if (transLrc != null) {
        lyrics.merge(transLrc);
      }
    } else if (data['lrc'] != null && data['lrc']['tlyric'] != null) {
      final transLrcContent = data['lrc']['tlyric'];
      final transLrc = Lyrics.fromString(transLrcContent);
      if (transLrc != null) {
        lyrics.merge(transLrc);
      }
    }

    return lyrics;
  }

  String _fixTimeTags(String lyric) {
    final regex = RegExp(r'\[(\d+:\d+):(\d+)\]');
    return lyric.replaceAllMapped(regex, (match) {
      return '[${match.group(1)}.${match.group(2)}]';
    });
  }
}

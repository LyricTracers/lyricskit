import 'dart:convert';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';

class QQMusicProvider implements LyricsProvider {
  static const String _searchBaseUrl =
      'https://c.y.qq.com/soso/fcgi-bin/client_search_cp';
  static const String _lyricsBaseUrl =
      'https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg';
  static const int _defaultSearchLimit = 10;
  static const int _defaultSearchOffset = 0;
  static const String _sourceName = 'QQ音乐';

  final HttpClientWrapper httpClient;

  QQMusicProvider({required this.httpClient});

  @override
  Future<Lyrics?> searchLyrics(LyricsSearchRequest request) async {
    final lyricsList = await searchAllLyrics(request);
    if (lyricsList.isEmpty) return null;
    return lyricsList.first;
  }

  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    final searchResults = await _search(request);
    if (searchResults.isEmpty) return [];

    final lyricsList = <Lyrics>[];
    for (final result in searchResults) {
      final lyrics = await _fetchLyrics(result['songmid'] as String);
      if (lyrics != null) {
        _setLyricsMetadata(lyrics, result);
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
      'p': _defaultSearchOffset.toString(),
      'n': request.limit.toString(),
      'format': 'json',
    };
  }

  HttpHeaders _buildRequestHeaders() {
    return HttpHeaders.rawMap({
      'Referer': 'https://y.qq.com/',
      'User-Agent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.4 Safari/605.1.15',
    });
  }

  List<Map<String, dynamic>> _parseSearchResponse(String responseBody) {
    final data = jsonDecode(responseBody);

    if (data['data'] == null || data['data']['song'] == null) {
      return [];
    }

    return List<Map<String, dynamic>>.from(data['data']['song']['list']);
  }

  Future<Lyrics?> _fetchLyrics(String songmid) async {
    final params = <String, String>{
      'songmid': songmid,
      'format': 'json',
    };

    final headers = _buildRequestHeaders();
    final response = await httpClient.get(
      _lyricsBaseUrl,
      query: params,
      headers: headers,
    );

    if (response.statusCode != 200) return null;

    return _parseLyricsResponse(response.body);
  }

  Lyrics? _parseLyricsResponse(String responseBody) {
    final data = jsonDecode(responseBody);
    String? lyricContent;

    if (data['lyric'] != null) {
      lyricContent = _decodeBase64(data['lyric']);
    }

    if (lyricContent == null || lyricContent.isEmpty) return null;

    return Lyrics.fromString(lyricContent);
  }

  String _decodeBase64(String encoded) {
    try {
      final decoded = base64Decode(encoded);
      return utf8.decode(decoded);
    } catch (e) {
      return '';
    }
  }
}

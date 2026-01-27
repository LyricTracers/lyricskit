import 'dart:convert';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import 'lyrics_provider.dart';

class NetEaseProvider implements LyricsProvider {
  static const String _searchBaseUrl = 'http://music.163.com/api/search/pc?';
  static const String _lyricsBaseUrl = 'http://music.163.com/api/song/lyric?';

  String? _cookie;

  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request) async {
    print('开始搜索歌词: ${request.searchTerm.searchKeyword}');
    final searchResults = await _search(request);
    print('搜索结果数量: ${searchResults.length}');
    if (searchResults.isEmpty) return [];

    final lyricsList = <Lyrics>[];
    for (final result in searchResults) {
      print('尝试获取歌词 ID: ${result['id']}');
      final lyrics = await _fetchLyrics(result['id'] as int);
      if (lyrics != null) {
        lyrics.idTags[IDTagKey('title')] = result['name'];
        if (result['artists'] != null &&
            (result['artists'] as List).isNotEmpty) {
          lyrics.idTags[IDTagKey('artist')] =
              (result['artists'] as List).first['name'];
        }
        if (result['album'] != null) {
          lyrics.idTags[IDTagKey('album')] = result['album']['name'];
        }
        lyrics.idTags[IDTagKey('source')] = '网易云音乐';
        lyricsList.add(lyrics);
        print('成功获取歌词');
      }
    }

    print('共获取到 ${lyricsList.length} 首歌词');
    return lyricsList;
  }

  @override
  Future<Lyrics?> searchLyrics(LyricsSearchRequest request) async {
    final lyricsList = await searchAllLyrics(request);
    if (lyricsList.isEmpty) return null;
    return lyricsList.first;
  }

  Future<List<Map<String, dynamic>>> _search(
    LyricsSearchRequest request,
  ) async {
    print('_search 开始执行');
    final params = <String, String>{
      's': request.searchTerm.searchKeyword,
      'offset': '0',
      'limit': '10',
      'type': '1',
    };
    print('请求参数: $params');

    final url = _searchBaseUrl;
    print('请求URL: $url');

    var headers = HttpHeaders.rawMap({
      'Referer': 'http://music.163.com/',
      'User-Agent':
          'Mozilla/5.0 (Macintosh; Intel Mac OS X 10_15_7) AppleWebKit/605.1.15 (KHTML, like Gecko) Version/15.4 Safari/605.1.15',
    });
    print('请求headers: $headers');

    print('开始第一次 POST 请求');
    try {
      final response = await Rhttp.post(
        url,
        query: params,
        headers: headers,
      );
      print('第一次请求完成，状态码: ${response.statusCode}');

      if (response.statusCode != 200) {
        print('第一次请求失败，状态码: ${response.statusCode}');
        return [];
      }

      final headerMap = response.headerMap;
      final setCookie = headerMap['set-cookie'];
      print('Set-Cookie: $setCookie');
      if (setCookie != null) {
        final cookieParts = setCookie.split(';');
        if (cookieParts.isNotEmpty) {
          _cookie = cookieParts.first;
          print('保存cookie: $_cookie');
        }
      }

      print('开始第二次 POST 请求');
      final response2 = await Rhttp.post(
        url,
        query: params,
        headers: headers.copyWith(
          name: HttpHeaderName.cookie,
          value: _cookie!,
        ),
      );
      print('第二次请求完成，状态码: ${response2.statusCode}');

      if (response2.statusCode != 200) {
        print('第二次请求失败，状态码: ${response2.statusCode}');
        return [];
      }

      print('开始解析响应');
      final data = jsonDecode(response2.body);
      print('响应数据: $data');
      if (data['result'] == null || data['result']['songs'] == null) {
        print('没有找到歌曲');
        return [];
      }

      final songs = data['result']['songs'];
      print('歌曲列表: $songs');
      return List<Map<String, dynamic>>.from(songs);
    } catch (e, stackTrace) {
      print('请求出错: $e');
      print('堆栈: $stackTrace');
      return [];
    }
  }

  Future<Lyrics?> _fetchLyrics(int id) async {
    final params = <String, String>{
      'id': id.toString(),
      'lv': '1',
      'kv': '1',
      'tv': '-1',
    };

    final url = _lyricsBaseUrl;

    var headers = HttpHeaders.empty;
    if (_cookie != null && _cookie!.isNotEmpty) {
      headers = headers.copyWith(
        name: HttpHeaderName.cookie,
        value: _cookie!,
      );
    }

    final response = await Rhttp.get(
      url,
      query: params,
      headers: headers,
    );

    if (response.statusCode != 200) return null;

    final data = jsonDecode(response.body);

    String? lyricContent;
    if (data['lrc'] != null && data['lrc']['lyric'] != null) {
      lyricContent = _fixTimeTags(data['lrc']['lyric']);
    }

    if (lyricContent == null || lyricContent.isEmpty) return null;

    final lyrics = Lyrics.fromString(lyricContent);
    return lyrics;
  }

  String _fixTimeTags(String lyric) {
    final regex = RegExp(r'\[(\d+:\d+):(\d+)\]');
    return lyric.replaceAllMapped(regex, (match) {
      return '[${match.group(1)}.${match.group(2)}]';
    });
  }
}

import 'dart:convert';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import 'qrc_decryptor.dart';

class QQMusicProvider implements LyricsProvider {
  static const String _searchBaseUrl =
      'https://c.y.qq.com/soso/fcgi-bin/client_search_cp';
  static const String _lyricsBaseUrl =
      'https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg';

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
      final lyrics2 = await _fetchLyrics3('${result['songid']}');
      if (lyrics2 != null) {
        _setLyricsMetadata(lyrics2, result);
        lyricsList.add(lyrics2);
      } else {
        final lyrics = await _fetchLyrics(result['songmid'] as String);
        if (lyrics != null) {
          _setLyricsMetadata(lyrics, result);
          lyricsList.add(lyrics);
        }
      }
      final Lyrics3 = await _fetchLyrics2(
          '${result['songid']}', result['songmid'] as String);
      if (Lyrics3 != null) {
        _setLyricsMetadata(Lyrics3, result);
        lyricsList.add(Lyrics3);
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

    if (result['songmid'] != null) {
      final songmid = result['songmid']?.toString() ?? '';
      lyrics.metadata = lyrics.metadata.copyWith({Key.serviceToken: songmid});
    }

    if (result['songmid'] != null) {
      final songmid = int.tryParse(result['songmid']!.toString()) ?? 0;
      final artworkURL =
          'http://imgcache.qq.com/music/photo/album/${songmid % 100}/$songmid.jpg';
      lyrics.metadata = lyrics.metadata.copyWith({Key.artworkURL: artworkURL});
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

  Future<Lyrics?> _fetchLyrics3(String musicid) async {
    final params = <String, String>{
      'version': '15',
      'miniversion': '82',
      'lrctype': '4',
      'musicid': musicid,
    };

    final headers = _buildRequestHeaders();
    final response = await httpClient.get(
      'https://c.y.qq.com/qqmusic/fcgi-bin/lyric_download.fcg',
      query: params,
      headers: headers,
    );

    if (response.statusCode != 200) return null;

    return _parseLyricsResponse3(response.body);
  }

  Future<Lyrics?> _parseLyricsResponse3(String responseBody) async {
    final regex = RegExp(r'CDATA\[(\S+)]]'); //CDATA\[(\S+?)\]\]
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

  Future<Lyrics?> _fetchLyrics2(String songId, String songMid) async {
    final data = <String, String>{
      "nobase64": "1",
      "format": 'json',
      "musicid": songId,
      "songmid": songMid,
    };
    final headers = _buildRequestHeaders();
    final response = await httpClient.get(
      "https://c.y.qq.com/lyric/fcgi-bin/fcg_query_lyric_new.fcg",
      query: data,
      headers: headers,
    );

    if (response.statusCode != 200) return null;

    return _parseLyricsResponse2(response.body);
  }

  Lyrics? _parseLyricsResponse2(String responseBody) {
    try {
      final data = jsonDecode(responseBody);

      if (data['retcode'] != 0 || data['code'] != 0) return null;

      final lyricContent = data['lyric'] as String?;
      if (lyricContent == null || lyricContent.isEmpty) return null;

      final lyrics = Lyrics.fromString(lyricContent);
      if (lyrics == null) return null;

      if (data['trans'] != null && data['trans'].toString().isNotEmpty) {
        final transContent = data['trans'] as String;
        if (transContent.isNotEmpty) {
          final transLrc = Lyrics.fromString(transContent);
          if (transLrc != null) {
            lyrics.merge(transLrc);
          }
        }
      }

      return lyrics;
    } catch (e) {
      print('parse lyrics response 2 error: $e');
      return null;
    }
  }

  Future<Lyrics?> _fetchLyrics(String songmid) async {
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

    return _parseLyricsResponse(response.body);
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

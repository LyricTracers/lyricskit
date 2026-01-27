import 'dart:convert';
import 'dart:typed_data';
import 'package:archive_gbk/archive.dart';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_line.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';

class KugouProvider implements LyricsProvider {
  static const String _searchBaseUrl = 'http://lyrics.kugou.com/search';
  static const String _lyricsBaseUrl = 'http://lyrics.kugou.com/download';
  static const String _sourceName = '酷狗音乐';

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
      final lyrics = await _fetchLyrics(result);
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
      print('酷狗搜索参数: $params');
      final response = await httpClient.get(
        _searchBaseUrl,
        query: params,
        headers: headers,
      );

      print('酷狗搜索响应状态: ${response.statusCode}');
      if (response.statusCode != 200) {
        print('酷狗搜索响应体: ${response.body}');
        return [];
      }

      return _parseSearchResponse(response.body);
    } catch (e) {
      print('酷狗搜索出错: $e');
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
      print('酷狗搜索响应数据: $data');

      if (data['candidates'] == null) {
        return [];
      }

      return List<Map<String, dynamic>>.from(data['candidates']);
    } catch (e) {
      print('酷狗解析响应出错: $e');
      return [];
    }
  }

  Future<Lyrics?> _fetchLyrics(Map<String, dynamic> result) async {
    final params = <String, String>{
      'id': result['id']?.toString() ?? '',
      'accesskey': result['accesskey']?.toString() ?? '',
      'fmt': 'krc',
      'charset': 'utf8',
      'client': 'pc',
      'ver': '1',
    };

    final headers = _buildRequestHeaders();

    try {
      print('酷狗歌词参数: $params');
      final response = await httpClient.get(
        _lyricsBaseUrl,
        query: params,
        headers: headers,
      );

      print('酷狗歌词响应状态: ${response.statusCode}');
      if (response.statusCode != 200) {
        print('酷狗歌词响应体: ${response.body}');
        return null;
      }

      return _parseLyricsResponse(response.body, result);
    } catch (e) {
      print('酷狗获取歌词出错: $e');
      return null;
    }
  }

  Lyrics? _parseLyricsResponse(
      String responseBody, Map<String, dynamic> searchResult) {
    try {
      final data = jsonDecode(responseBody);
      print('酷狗歌词响应数据: $data');

      if (data['content'] == null) return null;

      final krcContent = data['content'] as String;
      if (krcContent.isEmpty) return null;

      final decryptedContent = _decryptKugouKrc(krcContent);
      if (decryptedContent == null) return null;

      final lyrics = _parseKrcContent(decryptedContent!);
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

      print('酷狗最终返回Lyrics: 行数=${lyrics.lines.length}');
      return lyrics;
    } catch (e) {
      print('酷狗解析歌词出错: $e');
      return null;
    }
  }

  String? _decryptKugouKrc(String data) {
    try {
      final krcBytes = base64Decode(data);

      if (!_startsWithFlag(krcBytes)) {
        print('酷狗KRC格式不正确');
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
      print('酷狗解密KRC出错: $e');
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

  Lyrics? _parseKrcContent(String content) {
    final idTags = <IDTagKey, String>{};
    final id3TagRegex = RegExp(r'\[([a-zA-Z0-9_-]+):([^\]]+)\]');

    for (final match in id3TagRegex.allMatches(content)) {
      final key = match.group(1)?.trim();
      final value = match.group(2)?.trim();
      if (key != null && value != null && value.isNotEmpty) {
        idTags[IDTagKey(key)] = value;
      }
    }

    final lines = <LyricsLine>[];
    final krcLineRegex = RegExp(r'^\[(\d+),(\d+)\](.*)$', multiLine: true);

    for (final match in krcLineRegex.allMatches(content)) {
      final timeTagStr = match.group(1)!;
      final textContent = match.group(3)!;

      final timeTag = (int.tryParse(timeTagStr) ?? 0) / 1000.0;

      var lineContent = '';
      final inlineTagRegex = RegExp(r'<(\d+),(\d+),0>([^<]*)');
      for (final m in inlineTagRegex.allMatches(textContent)) {
        final fragment = m.group(3) ?? '';
        lineContent += fragment;
      }

      final line = LyricsLine(
        content: lineContent,
        position: timeTag,
      );

      lines.add(line);
    }

    if (lines.isEmpty) {
      return null;
    }

    return Lyrics(lines: lines, idTags: idTags);
  }
}

extension LyricsKugou on Lyrics {
  static Lyrics? kugouKrcContent(String content) {
    final idTags = <IDTagKey, String>{};
    final id3TagRegex = RegExp(r'\[([a-zA-Z0-9_-]+):([^\]]+)\]');

    for (final match in id3TagRegex.allMatches(content)) {
      final key = match.group(1)?.trim();
      final value = match.group(2)?.trim();
      if (key != null && value != null && value.isNotEmpty) {
        idTags[IDTagKey(key)] = value;
      }
    }

    final lines = <LyricsLine>[];
    final krcLineRegex = RegExp(r'^\[(\d+),(\d+)\](.*)$', multiLine: true);

    for (final match in krcLineRegex.allMatches(content)) {
      final timeTagStr = match.group(1)!;
      final durationStr = match.group(2)!;
      final textContent = match.group(3)!;

      final timeTag = (int.tryParse(timeTagStr) ?? 0) / 1000.0;
      final duration = (int.tryParse(durationStr) ?? 0) / 1000.0;

      var lineContent = '';
      final inlineTagRegex = RegExp(r'<(\d+),(\d+),0>([^<]*)');
      for (final m in inlineTagRegex.allMatches(textContent)) {
        final t1 = int.tryParse(m.group(1)!) ?? 0;
        final t2 = int.tryParse(m.group(2)!) ?? 0;
        final t = (t1 + t2) / 1000.0;
        final fragment = m.group(3) ?? '';
        lineContent += fragment;
      }

      final line = LyricsLine(
        content: lineContent,
        position: timeTag,
      );

      lines.add(line);
    }

    if (lines.isEmpty) {
      return null;
    }

    return Lyrics(lines: lines, idTags: idTags);
  }
}

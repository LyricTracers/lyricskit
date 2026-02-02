import 'dart:convert';
import 'dart:math';
import 'package:rhttp/rhttp.dart';
import '../core/lyrics.dart';
import '../core/lyrics_line_attachment.dart';
import '../core/lyrics_metadata.dart';
import '../model/lyrics_search_request.dart';
import '../http/http_client_wrapper.dart';
import 'lyrics_provider.dart';
import 'lyrics_provider_selection.dart';
import '../utils/qrc_decryptor.dart';
import '../cache/cache_manager.dart';

class QQMusicProviderV4 implements LyricsProvider {
  static const String _searchBaseUrl = 'https://u.y.qq.com/cgi-bin/musicu.fcg';

  static const String _sourceName = 'QQ音乐V4';
  static Set<String> _cacheIds = {};

  final HttpClientWrapper httpClient;
  String? _uid;
  String? _sid;
  String? _userip;
  bool _inited = false;
  Future<void>? _initFuture;
  final Random _random = Random();

  QQMusicProviderV4({required this.httpClient}) {
    _initFuture = _initSession();
  }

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

  void _setLyricsMetadata(Lyrics lyrics, Map<String, dynamic> result) {
    lyrics.idTags[IDTagKey('title')] = result['title'];
    lyrics.idTags[IDTagKey('artist')] = result['artist'];
    lyrics.idTags[IDTagKey('album')] = result['album'];
    lyrics.idTags[IDTagKey('source')] = _sourceName;

    if (result['duration'] != null) {
      final duration = result['duration'] as int? ?? 0;
      lyrics.idTags[IDTagKey('length')] = (duration / 1000).toString();
    }

    final metadataUpdates = <Key, Object>{};
    if (result['mid'] != null) {
      final mid = result['mid']?.toString() ?? '';
      metadataUpdates[Key.serviceToken] = mid;
    }

    if (result['mid'] != null) {
      final mid = int.tryParse(result['mid']!.toString()) ?? 0;
      final artworkURL =
          'http://imgcache.qq.com/music/photo/album/${mid % 100}/$mid.jpg';
      metadataUpdates[Key.artworkURL] = artworkURL;
    }

    if (metadataUpdates.isNotEmpty) {
      lyrics.metadata = lyrics.metadata.copyWith(metadataUpdates);
    }

    lyrics.idTags.remove(IDTagKey('qqMusicKana'));
  }

  Future<void> _initSession() async {
    if (_inited) return;

    try {
      final comm = {
        "ct": 11,
        "cv": "1003006",
        "v": "1003006",
        "os_ver": "15",
        "phonetype": "24122RKC7C",
        "rom":
            "Redmi/miro/miro:15/AE3A.240806.005/OS2.0.10.0.VOMCNXM:user/release-keys",
        "tmeAppID": "qqmusiclight",
        "nettype": "NETWORK_WIFI",
        "udid": "0",
      };

      final param = {"caller": 0, "uid": "0", "vkey": 0};

      final requestData = {
        "comm": comm,
        "request": {
          "method": "GetSession",
          "module": "music.getSession.session",
          "param": param,
        },
      };

      final response = await httpClient.post(
        _searchBaseUrl,
        body: HttpBody.json(requestData),
        headers: _buildRequestHeaders(),
      );

      if (response.statusCode != 200) {
        throw Exception('Init session failed: ${response.statusCode}');
      }

      final responseData = jsonDecode(response.body);
      if (responseData['code'] != 0 || responseData['request']['code'] != 0) {
        throw Exception('Init session API error: ${responseData['code']}');
      }

      final data = responseData['request']['data'] as Map<String, dynamic>;
      final session = data['session'] as Map<String, dynamic>;
      _uid = session['uid']?.toString();
      _sid = session['sid']?.toString();
      _userip = session['userip']?.toString();
      _inited = true;
    } catch (e) {
      print('init session error: $e');
      _inited = false;
    }
  }

  Future<Map<String, dynamic>> _request(
    String method,
    String module,
    Map<String, dynamic> param,
  ) async {
    await _initFuture;

    final comm = {
      "ct": 11,
      "cv": "1003006",
      "v": "1003006",
      "os_ver": "15",
      "phonetype": "24122RKC7C",
      "rom":
          "Redmi/miro/miro:15/AE3A.240806.005/OS2.0.10.0.VOMCNXM:user/release-keys",
      "tmeAppID": "qqmusiclight",
      "nettype": "NETWORK_WIFI",
      "udid": "0",
      if (_uid != null) "uid": _uid,
      if (_sid != null) "sid": _sid,
      if (_userip != null) "userip": _userip,
    };

    final requestData = {
      "comm": comm,
      "request": {
        "method": method,
        "module": module,
        "param": param,
      },
    };

    final response = await httpClient.post(
      _searchBaseUrl,
      body: HttpBody.json(requestData),
      headers: _buildRequestHeaders(),
    );

    if (response.statusCode != 200) {
      // throw Exception('API request failed: ${response.statusCode}');
      print('API request failed: ${response.statusCode}');
    }

    final responseData = jsonDecode(response.body);
    if (responseData['code'] != 0 || responseData['request']['code'] != 0) {
      // throw Exception('API error: ${responseData['code']}');
      print('API error: ${responseData['code']}');
    }

    return responseData['request']['data'] as Map<String, dynamic>;
  }

  Future<List<Map<String, dynamic>>> _search(
    LyricsSearchRequest request,
  ) async {
    final pagesize = 20;
    final searchId = (_random.nextInt(20) + 1) * 18014398509481984 +
        _random.nextInt(4194304) * 4294967296 +
        (DateTime.now().millisecondsSinceEpoch % 86400000);

    final param = {
      "search_id": searchId,
      "remoteplace": "search.android.keyboard",
      "query": request.searchTerm.searchKeyword,
      "search_type": 0,
      "num_per_page": pagesize,
      "page_num": 1,
      "highlight": 0,
      "nqc_flag": 0,
      "page_id": 1,
      "grp": 1,
    };

    final data = await _request(
      "DoSearchForQQMusicLite",
      "music.search.SearchCgiService",
      param,
    );

    final body = data['body'] as Map<String, dynamic>;
    final itemSong = body['item_song'] as List<dynamic>? ?? [];
    final results = <Map<String, dynamic>>[];

    for (final item in itemSong) {
      final singers = item['singer'] as List<dynamic>? ?? [];
      final singerNames = singers.map((s) => s['name'] as String).toList();
      results.add({
        'id': item['id']?.toString(),
        'mid': item['mid']?.toString(),
        'title': item['title']?.toString(),
        'subtitle': item['subtitle']?.toString(),
        'artist': singerNames.isNotEmpty ? singerNames.first : '',
        'album': item['album']?['name']?.toString(),
        'duration': item['interval'] as int?,
      });
    }

    return results;
  }

  Future<Lyrics?> _fetchLyrics(Map<String, dynamic> result,
      {required SearchTerm searchTerm}) async {
    final title = result['title'] as String? ?? searchTerm.title ?? '';
    final artist = result['artist'] as String? ?? searchTerm.artist ?? '';
    final album = result['album'] as String? ?? '';
    final duration = result['duration'] as int? ?? 0;
    final mid = result['mid'] as String? ?? '';
    final id = result['id'] as String? ?? '';

    if (title.isEmpty || album.isEmpty || id.isEmpty || duration == 0) {
      return null;
    }

    final cacheKey = '${LyricsProviderType.qqMusicV4.name}:$title:$artist:$id';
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

    final param = {
      "albumName": _base64Encode(album),
      "crypt": 1,
      "ct": 19,
      "cv": 2111,
      "interval": duration ~/ 1000,
      "lrc_t": 0,
      "qrc": 1,
      "qrc_t": 0,
      "roma": 1,
      "roma_t": 0,
      "singerName": _base64Encode(artist),
      "songID": int.parse(id),
      "songName": _base64Encode(title),
      "trans": 1,
      "trans_t": 0,
      "type": 0,
    };

    final response = await _request(
      "GetPlayLyricInfo",
      "music.musichallSong.PlayLyricInfo",
      param,
    );

    final lyrics = await _parseLyricsResponse(response);

    if (lyrics != null) {
      _setLyricsMetadata(lyrics, result);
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

  Future<Lyrics?> _parseLyricsResponse(Map<String, dynamic> response) async {
    final lyric = response['lyric'] as String?;
    if (lyric == null || lyric.isEmpty) return null;

    final qrcT = response['qrc_t'] as int? ?? 0;
    final lrcT = response['lrc_t'] as int? ?? 0;
    final lrcTypeStr = (qrcT != 0 ? qrcT : lrcT);

    if (lrcTypeStr == 0) return null;

    Lyrics? lyrics;

    try {
      final decryptedLyric = await qrcDecrypt(
        encryptedQrc: lyric,
        isLocal: false,
      );

      if (decryptedLyric == null || decryptedLyric.isEmpty) return null;
      lyrics = Lyrics.fromQQString(decryptedLyric);

      if (lyrics == null) return null;
    } catch (e) {
      print('parse lyric error: $e');
      return null;
    }

    final trans = response['trans'] as String?;
    if (trans != null && trans.isNotEmpty) {
      final transT = response['trans_t'] as int? ?? 0;
      if (transT != 0) {
        try {
          final decryptedTrans = await qrcDecrypt(
            encryptedQrc: trans,
            isLocal: false,
          );

          if (decryptedTrans != null && decryptedTrans.isNotEmpty) {
            final transLyrics = Lyrics.fromString(decryptedTrans);
            if (transLyrics != null) {
              lyrics.merge(transLyrics, tag: Tag.translation());
            }
          }
        } catch (e) {
          print('parse trans error: $e');
        }
      }
    }

    final roma = response['roma'] as String?;
    if (roma != null && roma.isNotEmpty) {
      final romaT = response['roma_t'] as int? ?? 0;
      if (romaT != 0) {
        try {
          final decryptedRoma = await qrcDecrypt(
            encryptedQrc: roma,
            isLocal: false,
          );

          if (decryptedRoma != null && decryptedRoma.isNotEmpty) {
            final romaLyrics = Lyrics.fromString(decryptedRoma);
            if (romaLyrics != null) {
              lyrics.merge(romaLyrics, tag: Tag.romaji);
            }
          }
        } catch (e) {
          print('parse roma error: $e');
        }
      }
    }

    if (lyrics.lines.isEmpty) return null;
    return lyrics;
  }

  String _base64Encode(String input) {
    final encoded = utf8.encode(input);
    return base64Encode(encoded);
  }

  HttpHeaders _buildRequestHeaders() {
    return HttpHeaders.rawMap({
      'cookie': 'tmeLoginType=-1;',
      'content-type': 'application/json',
      'accept-encoding': 'gzip',
      'user-agent': 'okhttp/3.14.9',
    });
  }
}

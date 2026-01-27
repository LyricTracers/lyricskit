import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';

abstract class LyricsProvider {
  Future<Lyrics?> searchLyrics(LyricsSearchRequest request);
}

enum LyricsService {
  netease,
  qq,
  kugou,
  gecimi,
  syair,
}
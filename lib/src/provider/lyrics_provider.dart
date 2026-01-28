import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';

abstract class LyricsProvider {
  Future<List<Lyrics>> searchAllLyrics(LyricsSearchRequest request);
}

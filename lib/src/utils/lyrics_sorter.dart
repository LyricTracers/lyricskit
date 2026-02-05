import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';

class LyricsSorter {
  static final Map<String, String> _cleanTextCache = {};
  static const int _maxCacheSize = 50;
  static final List<String> _cacheKeys = [];

  static List<Lyrics> sortByMatchScore(
    List<Lyrics> lyrics,
    SearchTerm searchTerm,
  ) {
    final searchTitle = (searchTerm.title ?? '').toLowerCase();
    final searchArtist = (searchTerm.artist ?? '').toLowerCase();
    final searchKeyword = searchTerm.searchKeyword.toLowerCase();

    final useKeyword = searchTitle.isEmpty && searchArtist.isEmpty;

    final scoredLyrics = lyrics.map((lyric) {
      final title = (lyric.idTags[IDTagKey('title')] ?? '').toLowerCase();
      final artist = (lyric.idTags[IDTagKey('artist')] ?? '').toLowerCase();

      double titleScore;
      double artistScore;

      if (useKeyword) {
        titleScore = _calculateTitleMatchScore(title, searchKeyword);
        artistScore = _calculateTitleMatchScore(artist, searchKeyword);
      } else {
        titleScore = _calculateTitleMatchScore(title, searchTitle);
        artistScore = _calculateTitleMatchScore(artist, searchArtist);
      }

      final totalScore = titleScore * 0.65 + artistScore * 0.35;

      return MapEntry(lyric, totalScore);
    }).toList();

    scoredLyrics.sort((a, b) => b.value.compareTo(a.value));

    return scoredLyrics.map((e) => e.key).toList();
  }

  static double _calculateTitleMatchScore(String text, String searchTerm) {
    if (text.isEmpty || searchTerm.isEmpty) return 0.0;

    if (text == searchTerm) {
      return 2.0;
    }

    if (text.contains(searchTerm)) {
      final index = text.indexOf(searchTerm);
      final positionScore = 1.0 - (index / text.length) * 0.3;
      return positionScore;
    }

    final cleanedText = _getCleanedText(text);
    final cleanedSearchTerm = _getCleanedText(searchTerm);

    if (cleanedText.isEmpty || cleanedSearchTerm.isEmpty) {
      return 0.0;
    }

    if (cleanedText == cleanedSearchTerm) {
      return 1.8;
    }

    if (cleanedText.contains(cleanedSearchTerm)) {
      final index = cleanedText.indexOf(cleanedSearchTerm);
      final positionScore = 1.0 - (index / cleanedText.length) * 0.3;
      return positionScore * 0.9;
    }

    final words = cleanedSearchTerm.split(' ');
    int matchCount = 0;
    for (final word in words) {
      if (word.isNotEmpty && cleanedText.contains(word)) {
        matchCount++;
      }
    }

    if (matchCount > 0) {
      return matchCount / words.length * 0.8 * 0.9;
    }

    return 0.0;
  }

  static String _getCleanedText(String text) {
    if (_cleanTextCache.containsKey(text)) {
      return _cleanTextCache[text]!;
    }

    final cleaned = _removeParenthesesContent(text);
    _cleanTextCache[text] = cleaned;
    _cacheKeys.add(text);

    if (_cacheKeys.length > _maxCacheSize) {
      final oldestKey = _cacheKeys.removeAt(0);
      _cleanTextCache.remove(oldestKey);
    }

    return cleaned;
  }

  static String _removeParenthesesContent(String text) {
    final result = StringBuffer();
    int depth = 0;

    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '(' || char == '（') {
        depth++;
      } else if (char == ')' || char == '）') {
        if (depth > 0) {
          depth--;
        }
      } else if (depth == 0) {
        result.write(char);
      }
    }

    return result.toString().trim();
  }
}

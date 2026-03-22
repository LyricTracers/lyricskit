import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import '../provider/lyrics_provider_selection.dart';

class CacheKeyInfo {
  final String cacheKey;
  final String title;
  final String artist;
  final String providerType;

  CacheKeyInfo({
    required this.cacheKey,
    required this.title,
    required this.artist,
    required this.providerType,
  });

  static CacheKeyInfo? fromCacheKey(String cacheKey) {
    final parts = cacheKey.split(':');
    if (parts.length < 3) return null;

    final providerType = parts[0];
    final title = parts[1];
    final artist = parts.sublist(2, parts.length - 1).join(':');

    return CacheKeyInfo(
      cacheKey: cacheKey,
      title: title,
      artist: artist,
      providerType: providerType,
    );
  }

  LyricsProviderType? get providerTypeEnum {
    return LyricsProviderType.fromString(providerType);
  }
}

class LyricsSorter {
  static List<CacheKeyInfo> sortCacheKeysByMatchScore(
    List<String> cacheKeys,
    String searchTitle,
    String searchArtist,
  ) {
    final title = _normalize(searchTitle);
    final artist = _normalize(searchArtist);

    final scoredCacheKeys = cacheKeys.map((cacheKey) {
      final info = CacheKeyInfo.fromCacheKey(cacheKey);
      if (info == null) {
        return MapEntry<CacheKeyInfo?, double>(null, 0.0);
      }

      final infoTitle = _normalize(info.title);
      final infoArtist = _normalize(info.artist);

      final titleScore = _calculateMatchScore(infoTitle, title);
      final artistScore = _calculateMatchScore(infoArtist, artist);

      final totalScore = titleScore * 0.65 + artistScore * 0.35;

      return MapEntry<CacheKeyInfo?, double>(info, totalScore);
    }).toList();

    scoredCacheKeys.sort((a, b) => b.value.compareTo(a.value));

    return scoredCacheKeys.map((e) => e.key!).toList();
  }

  static List<Lyrics> sortByMatchScore(
    List<Lyrics> lyrics,
    SearchTerm searchTerm,
  ) {
    final searchTitle = _normalize(searchTerm.title ?? '');
    final searchArtist = _normalize(searchTerm.artist ?? '');
    final searchKeyword = _normalize(searchTerm.searchKeyword);

    final useKeyword = searchTitle.isEmpty && searchArtist.isEmpty;
    final searchTerms = useKeyword
        ? _extractKeywords(searchKeyword)
        : [..._extractKeywords(searchTitle), ..._extractKeywords(searchArtist)];

    final scoredLyrics = lyrics.map((lyric) {
      final title = _normalize(lyric.idTags[IDTagKey('title')] ?? '');
      final artist = _normalize(lyric.idTags[IDTagKey('artist')] ?? '');

      double titleScore;
      double artistScore;

      if (useKeyword) {
        titleScore = _calculateMatchScore(title, searchKeyword);
        artistScore = _calculateMatchScore(artist, searchKeyword);
      } else {
        titleScore = _calculateMatchScore(title, searchTitle);
        artistScore = _calculateMatchScore(artist, searchArtist);
      }

      final keywordBonus = _calculateKeywordBonus(title, artist, searchTerms);
      final totalScore =
          titleScore * 0.55 + artistScore * 0.30 + keywordBonus * 0.15;

      return MapEntry<Lyrics, double>(lyric, totalScore);
    }).toList();

    scoredLyrics.sort((a, b) => b.value.compareTo(a.value));

    return scoredLyrics.map((e) => e.key).toList();
  }

  static String _normalize(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[\s\-_]+'), ' ')
        .replaceAll(RegExp(r'[^\w\s\u4e00-\u9fa5]'), '')
        .trim();
  }

  static List<String> _extractKeywords(String text) {
    return text.split(RegExp(r'[\s,、]+')).where((w) => w.isNotEmpty).toList();
  }

  static double _calculateKeywordBonus(
    String title,
    String artist,
    List<String> searchTerms,
  ) {
    if (searchTerms.isEmpty) return 0.0;

    final combined = '$title $artist';
    int matchCount = 0;

    for (final term in searchTerms) {
      if (combined.contains(term)) {
        matchCount++;
      }
    }

    return matchCount / searchTerms.length;
  }

  static double _calculateMatchScore(String text, String searchTerm) {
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

    final words = cleanedSearchTerm.split(RegExp(r'\s+'));
    int matchCount = 0;
    for (final word in words) {
      if (word.isNotEmpty && cleanedText.contains(word)) {
        matchCount++;
      }
    }

    if (matchCount > 0) {
      return matchCount / words.length * 0.8 * 0.9;
    }

    final similarity = _calculateSimilarity(cleanedText, cleanedSearchTerm);
    if (similarity > 0.7) {
      return similarity * 0.5;
    }

    return 0.0;
  }

  static double _calculateSimilarity(String s1, String s2) {
    if (s1 == s2) return 1.0;
    if (s1.isEmpty || s2.isEmpty) return 0.0;

    final len1 = s1.length;
    final len2 = s2.length;
    final maxLen = len1 > len2 ? len1 : len2;
    if (maxLen == 0) return 1.0;

    int distance = _levenshteinDistance(s1, s2);
    return 1.0 - distance / maxLen;
  }

  static int _levenshteinDistance(String s1, String s2) {
    if (s1 == s2) return 0;
    if (s1.isEmpty) return s2.length;
    if (s2.isEmpty) return s1.length;

    List<int> prev = List<int>.generate(s2.length + 1, (i) => i);
    List<int> curr = List<int>.filled(s2.length + 1, 0);

    for (int i = 1; i <= s1.length; i++) {
      curr[0] = i;
      for (int j = 1; j <= s2.length; j++) {
        int cost = s1[i - 1] == s2[j - 1] ? 0 : 1;
        curr[j] = [
          prev[j] + 1,
          curr[j - 1] + 1,
          prev[j - 1] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
      final temp = prev;
      prev = curr;
      curr = temp;
    }

    return prev[s2.length];
  }

  static String _getCleanedText(String text) {
    return _removeParenthesesContent(text);
  }

  static String _removeParenthesesContent(String text) {
    final result = StringBuffer();
    int depth = 0;

    for (int i = 0; i < text.length; i++) {
      final char = text[i];
      if (char == '(' || char == '（' || char == '[' || char == '【') {
        depth++;
      } else if (char == ')' || char == '）' || char == ']' || char == '】') {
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

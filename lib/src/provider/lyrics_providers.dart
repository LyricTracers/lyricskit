import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import 'http_providers.dart';

part 'lyrics_providers.g.dart';

@riverpod
class CombinedSearch extends _$CombinedSearch {
  @override
  Future<List<Lyrics>> build(LyricsSearchRequest request) async {
    final results = <Lyrics>[];

    final netEaseProvider = ref.read(netEaseProviderProvider);
    final qqMusicProvider = ref.read(qqMusicProviderProvider);
    final kugouProvider = ref.read(kugouProviderProvider);
    final kugouProviderV2 = ref.read(kugouProviderV2Provider);

    final futures = <Future<List<Lyrics>>>[
      netEaseProvider.searchAllLyrics(request),
      qqMusicProvider.searchAllLyrics(request),
      kugouProvider.searchAllLyrics(request),
      kugouProviderV2.searchAllLyrics(request),
    ];

    for (final future in futures) {
      try {
        final lyrics = await future;
        if (lyrics.isNotEmpty) {
          results.addAll(lyrics);
          final sortedResults = _sortByMatchScore(results, request);
          if (ref.mounted) {
            state = AsyncData([...sortedResults]);
          }
        }
      } catch (e) {
        print('搜索出错: $e');
      }
    }

    final sortedResults = _sortByMatchScore(results, request);
    return sortedResults;
  }

  List<Lyrics> _sortByMatchScore(
      List<Lyrics> lyrics, LyricsSearchRequest request) {
    final searchTerm = request.searchTerm;
    final searchTitle = (searchTerm.title ?? '').toLowerCase();
    final searchArtist = (searchTerm.artist ?? '').toLowerCase();
    final searchKeyword = searchTerm.searchKeyword.toLowerCase();

    final scoredLyrics = lyrics.map((lyric) {
      final title = (lyric.idTags[IDTagKey('title')] ?? '').toLowerCase();
      final artist = (lyric.idTags[IDTagKey('artist')] ?? '').toLowerCase();

      double titleScore = 0.0;
      double artistScore = 0.0;

      if (searchTitle.isNotEmpty) {
        titleScore = _calculateTitleMatchScore(title, searchTitle);
      } else {
        titleScore = _calculateTitleMatchScore(title, searchKeyword);
      }

      if (searchArtist.isNotEmpty) {
        artistScore = _calculateTitleMatchScore(artist, searchArtist);
      } else {
        artistScore = _calculateTitleMatchScore(artist, searchKeyword);
      }

      final totalScore = titleScore * 0.9 + artistScore * 0.1;

      return MapEntry(lyric, totalScore);
    }).toList();

    scoredLyrics.sort((a, b) => b.value.compareTo(a.value));

    return scoredLyrics.map((e) => e.key).toList();
  }

  double _calculateTitleMatchScore(String text, String searchTerm) {
    if (text.isEmpty || searchTerm.isEmpty) return 0.0;

    if (text == searchTerm) {
      return 2.0;
    }

    if (text.contains(searchTerm)) {
      final index = text.indexOf(searchTerm);
      final positionScore = 1.0 - (index / text.length) * 0.3;
      return positionScore;
    }

    final words = searchTerm.split(' ');
    int matchCount = 0;
    for (final word in words) {
      if (word.isNotEmpty && text.contains(word)) {
        matchCount++;
      }
    }

    if (matchCount > 0) {
      return matchCount / words.length * 0.8;
    }

    return 0.0;
  }
}

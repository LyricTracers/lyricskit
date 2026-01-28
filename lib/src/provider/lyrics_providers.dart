import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import 'http_providers.dart';
import 'lyrics_provider_selection.dart';

part 'lyrics_providers.g.dart';

@riverpod
class CombinedSearch extends _$CombinedSearch {
  @override
  Future<List<Lyrics>> build(LyricsSearchRequest request) async {
    final results = <Lyrics>[];

    final providerSelection =
        ref.read(lyricsProviderSelectionProvider.notifier);
    final selectedProviders = providerSelection.state;

    final futures = <Future<List<Lyrics>>>[];

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.netEase)) {
      final netEaseProvider = ref.read(netEaseProviderProvider);
      futures.add(netEaseProvider.searchAllLyrics(request));
    }

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.qqMusicV1)) {
      final qqMusicProviderV1 = ref.read(qqMusicProviderV1Provider);
      futures.add(qqMusicProviderV1.searchAllLyrics(request));
    }

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.qqMusicV2)) {
      final qqMusicProviderV2 = ref.read(qqMusicProviderV2Provider);
      futures.add(qqMusicProviderV2.searchAllLyrics(request));
    }

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.qqMusicV3)) {
      final qqMusicProviderV3 = ref.read(qqMusicProviderV3Provider);
      futures.add(qqMusicProviderV3.searchAllLyrics(request));
    }

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.qqMusicV4)) {
      final qqMusicProviderV4 = ref.read(qqMusicProviderV4Provider);
      futures.add(qqMusicProviderV4.searchAllLyrics(request));
    }

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.kugou)) {
      final kugouProvider = ref.read(kugouProviderProvider);
      futures.add(kugouProvider.searchAllLyrics(request));
    }

    if (selectedProviders.isEmpty ||
        selectedProviders.contains(LyricsProviderType.kugouV2)) {
      final kugouProviderV2 = ref.read(kugouProviderV2Provider);
      futures.add(kugouProviderV2.searchAllLyrics(request));
    }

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

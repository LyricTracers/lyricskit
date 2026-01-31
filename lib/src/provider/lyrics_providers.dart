import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import 'http_providers.dart';
import 'lyrics_provider_selection.dart';
import '../utils/lyrics_sorter.dart';

part 'lyrics_providers.g.dart';

@riverpod
class CombinedSearch extends _$CombinedSearch {
  @override
  Future<List<Lyrics>> build(LyricsSearchRequest request) async {
    final results = <Lyrics>[];

    final providerSelectionFuture =
        ref.read(lyricsProviderSelectionProvider.future);
    final providerSelection = await providerSelectionFuture;

    final futures = <Future<List<Lyrics>>>[];
    if (providerSelection.isEmpty ||
        providerSelection.contains(LyricsProviderType.netEase)) {
      final netEaseProvider = ref.read(netEaseProviderProvider);
      futures.add(netEaseProvider.searchAllLyrics(request));
    }

    if (providerSelection.contains(LyricsProviderType.qqMusicV1)) {
      final qqMusicProviderV1 = ref.read(qqMusicProviderV1Provider);
      futures.add(qqMusicProviderV1.searchAllLyrics(request));
    }

    if (providerSelection.contains(LyricsProviderType.qqMusicV2)) {
      final qqMusicProviderV2 = ref.read(qqMusicProviderV2Provider);
      futures.add(qqMusicProviderV2.searchAllLyrics(request));
    }

    if (providerSelection.contains(LyricsProviderType.qqMusicV3)) {
      final qqMusicProviderV3 = ref.read(qqMusicProviderV3Provider);
      futures.add(qqMusicProviderV3.searchAllLyrics(request));
    }

    if (providerSelection.isEmpty ||
        providerSelection.contains(LyricsProviderType.qqMusicV4)) {
      final qqMusicProviderV4 = ref.read(qqMusicProviderV4Provider);
      futures.add(qqMusicProviderV4.searchAllLyrics(request));
    }

    if (providerSelection.contains(LyricsProviderType.kugou)) {
      final kugouProvider = ref.read(kugouProviderProvider);
      futures.add(kugouProvider.searchAllLyrics(request));
    }

    if (providerSelection.isEmpty ||
        providerSelection.contains(LyricsProviderType.kugouV2)) {
      final kugouProviderV2 = ref.read(kugouProviderV2Provider);
      futures.add(kugouProviderV2.searchAllLyrics(request));
    }

    for (final future in futures) {
      try {
        final lyrics = await future;
        if (lyrics.isNotEmpty) {
          results.addAll(lyrics);
          final sortedResults = LyricsSorter.sortByMatchScore(results, request);
          if (ref.mounted) {
            state = AsyncData([...sortedResults]);
          }
        }
      } catch (e) {
        print('搜索出错: $e');
      }
    }

    final sortedResults = LyricsSorter.sortByMatchScore(results, request);
    return sortedResults;
  }
}

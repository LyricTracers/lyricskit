import 'package:lyricskit/lyricskit.dart';
import 'package:riverpod/misc.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
part 'lyrics_providers.g.dart';

@riverpod
class CombinedSearch extends _$CombinedSearch {
  static Map<LyricsProviderType, ProviderBase<LyricsProvider>> providerMap = {
    LyricsProviderType.netEase: netEaseProviderProvider,
    LyricsProviderType.qqMusicV1: qqMusicProviderV1Provider,
    LyricsProviderType.qqMusicV2: qqMusicProviderV2Provider,
    LyricsProviderType.qqMusicV3: qqMusicProviderV3Provider,
    LyricsProviderType.qqMusicV4: qqMusicProviderV4Provider,
    LyricsProviderType.kugou: kugouProviderProvider,
    LyricsProviderType.kugouV2: kugouProviderV2Provider,
  };

  @override
  Future<List<Lyrics>> build(SearchTerm request,
      {bool sorted = false, Set<LyricsProviderType>? baseProviderType}) async {
    var providerSelection = baseProviderType;
    if (providerSelection == null) {
      providerSelection =
          await ref.read(lyricsProviderSelectionProvider.future);
    }
    final selection =
        providerSelection!.isEmpty ? providerMap.keys : providerSelection;

    final providerTypes = selection.where(providerMap.containsKey).toList();

    final results = <Lyrics>[];
    Object? lastException;
    StackTrace? lastStackTrace;

    final futures = providerTypes.map((type) async {
      try {
        return await ref.read(providerMap[type]!).searchAllLyrics(request);
      } catch (e, s) {
        lastException = e;
        lastStackTrace = s;
        return <Lyrics>[];
      }
    }).toList();

    final allResults = await Future.wait(futures);

    for (final lyrics in allResults) {
      if (lyrics.isNotEmpty) {
        results.addAll(lyrics);
      }
    }

    print("=====results:${results.length}===${sorted}=====");

    if (results.isEmpty && lastException != null && lastStackTrace != null) {
      state = AsyncError(lastException!, lastStackTrace!);
      Error.throwWithStackTrace(lastException!, lastStackTrace!);
    }

    if (sorted) {
      final sortedResults = LyricsSorter.sortByMatchScore(results, request);
      state = AsyncData(sortedResults);
      print("====sortedResults:${sortedResults}===========");
      return sortedResults;
    }

    state = AsyncData(results);
    return results;
  }
}

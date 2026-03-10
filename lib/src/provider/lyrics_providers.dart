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
  Future<List<Lyrics>> build(LyricsSearchRequest request) async {
    final results = <Lyrics>[];

    final providerSelection =
        await ref.read(lyricsProviderSelectionProvider.future);
    final selection =
        providerSelection.isEmpty ? providerMap.keys : providerSelection;

    final futures = selection
        .where(providerMap.containsKey)
        .map((type) => ref.read(providerMap[type]!).searchAllLyrics(request));

    for (final future in futures) {
      try {
        final lyrics = await future;
        if (lyrics.isNotEmpty) {
          results.addAll(lyrics);
          if (ref.mounted) {
            state = AsyncData([...results]);
          }
        }
      } catch (e) {
        print('搜索出错: $e');
      }
    }

    return results;
  }
}

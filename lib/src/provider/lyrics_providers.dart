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

    final futures = <Future<List<Lyrics>>>[
      netEaseProvider.searchAllLyrics(request),
      qqMusicProvider.searchAllLyrics(request),
    ];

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

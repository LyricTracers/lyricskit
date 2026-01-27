import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../core/lyrics.dart';
import '../model/lyrics_search_request.dart';
import 'http_providers.dart';

part 'lyrics_providers.g.dart';

@riverpod
class LyricsSearch extends _$LyricsSearch {
  @override
  Future<List<Lyrics>> build(LyricsSearchRequest request) async {
    final provider = ref.read(netEaseProviderProvider);
    return await provider.searchAllLyrics(request);
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    state = await AsyncValue.guard(() async {
      final provider = ref.read(netEaseProviderProvider);
      return await provider.searchAllLyrics(request);
    });
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'provider_selection.g.dart';

enum LyricsProvider {
  netEase('网易云音乐'),
  qqMusicV1('QQ音乐V1'),
  qqMusicV2('QQ音乐V2'),
  qqMusicV3('QQ音乐V3'),
  qqMusicV4('QQ音乐V4'),
  kugou('酷狗音乐V1'),
  kugouV2('酷狗音乐V2');

  final String displayName;
  const LyricsProvider(this.displayName);
}

@riverpod
class LyricsProviderSelection extends _$LyricsProviderSelection {
  @override
  Set<LyricsProvider> build() {
    return {};
  }

  void toggleProvider(LyricsProvider provider) {
    if (state.contains(provider)) {
      state = state.where((p) => p != provider).toSet();
    } else {
      state = {...state, provider};
    }
  }

  void clearAll() {
    state = {};
  }

  void selectAll() {
    state = LyricsProvider.values.toSet();
  }

  bool isSelected(LyricsProvider provider) {
    return state.contains(provider);
  }

  bool get isEmpty => state.isEmpty;
}

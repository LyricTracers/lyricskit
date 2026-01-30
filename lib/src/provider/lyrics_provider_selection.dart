import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'lyrics_provider_selection.g.dart';

const String _lyricsProviderSelectionKey = 'lyrics_provider_selection';

enum LyricsProviderType {
  netEase('网易云音乐'),
  qqMusicV1('QQ音乐V1'),
  qqMusicV2('QQ音乐V2'),
  qqMusicV3('QQ音乐V3'),
  qqMusicV4('QQ音乐V4'),
  kugou('酷狗音乐V1'),
  kugouV2('酷狗音乐V2');

  final String displayName;
  const LyricsProviderType(this.displayName);

  static LyricsProviderType? fromString(String value) {
    return LyricsProviderType.values.firstWhere(
      (e) => e.name == value,
      orElse: () => LyricsProviderType.netEase,
    );
  }
}

@riverpod
Future<Set<LyricsProviderType>> loadLyricsProviderSelection(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  final providerNames = prefs.getStringList(_lyricsProviderSelectionKey);
  if (providerNames != null && providerNames.isNotEmpty) {
    return providerNames
        .map((name) => LyricsProviderType.fromString(name))
        .whereType<LyricsProviderType>()
        .toSet();
  }
  return {
    LyricsProviderType.netEase,
    LyricsProviderType.qqMusicV4,
    LyricsProviderType.kugouV2
  };
}

@riverpod
class LyricsProviderSelection extends _$LyricsProviderSelection {
  @override
  Set<LyricsProviderType> build() {
    final asyncValue = ref.read(loadLyricsProviderSelectionProvider);
    return asyncValue.when(
      data: (providers) => providers,
      loading: () => {
        LyricsProviderType.netEase,
        LyricsProviderType.qqMusicV4,
        LyricsProviderType.kugouV2
      },
      error: (_, __) => {
        LyricsProviderType.netEase,
        LyricsProviderType.qqMusicV4,
        LyricsProviderType.kugouV2
      },
    );
  }

  Future<void> toggleProvider(LyricsProviderType provider) async {
    if (state.contains(provider)) {
      state = state.where((p) => p != provider).toSet();
    } else {
      state = {...state, provider};
    }
    await _saveToPrefs();
  }

  Future<void> clearAll() async {
    state = {};
    await _saveToPrefs();
  }

  Future<void> selectAll() async {
    state = LyricsProviderType.values.toSet();
    await _saveToPrefs();
  }

  Future<void> _saveToPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final providerNames = state.map((p) => p.name).toList();
    await prefs.setStringList(_lyricsProviderSelectionKey, providerNames);
  }

  bool isSelected(LyricsProviderType provider) {
    return state.contains(provider);
  }

  bool get isEmpty => state.isEmpty;
}

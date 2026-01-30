import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'tray_font_provider.g.dart';

const String _trayFontSizeKey = 'tray_font_size';

@riverpod
Future<double> loadTrayFontSize(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  final savedSize = prefs.getDouble(_trayFontSizeKey);
  return savedSize?.clamp(12.0, 15.0) ?? 14.0;
}

@riverpod
class TrayFontSize extends _$TrayFontSize {
  @override
  double build() {
    final asyncValue = ref.watch(loadTrayFontSizeProvider);
    return asyncValue.when(
      data: (size) => size,
      loading: () => 14.0,
      error: (_, __) => 14.0,
    );
  }

  Future<void> setFontSize(double value) async {
    final clampedValue = value.clamp(12.0, 15.0);
    state = clampedValue;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_trayFontSizeKey, clampedValue);
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'tray_font_provider.g.dart';

const String _trayFontSizeKey = 'tray_font_size';

@riverpod
class TrayFontSize extends _$TrayFontSize {
  @override
  Future<double> build() async {
    final prefs = await SharedPreferences.getInstance();
    final savedSize = prefs.getDouble(_trayFontSizeKey);
    print('TrayFontSize build: $savedSize');
    return savedSize?.clamp(12.0, 15.0) ?? 14.0;
  }

  Future<void> setFontSize(double value) async {
    final clampedValue = value.clamp(12.0, 15.0);
    state = AsyncValue.data(clampedValue);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_trayFontSizeKey, clampedValue);
  }
}

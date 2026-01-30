import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'sync_enabled_provider.g.dart';

const String _syncEnabledKey = 'sync_enabled';

@riverpod
class SyncEnabled extends _$SyncEnabled {
  @override
  bool build() {
    return true;
  }

  Future<void> loadFromPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getBool(_syncEnabledKey) ?? true;
  }

  Future<void> toggle(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_syncEnabledKey, value);
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'sync_enabled_provider.g.dart';

const String _syncEnabledKey = 'sync_enabled';

@riverpod
class SyncEnabled extends _$SyncEnabled {
  @override
  Future<bool> build() async {
    final prefs = await SharedPreferences.getInstance();
    final savedValue = prefs.getBool(_syncEnabledKey);
    return savedValue ?? true;
  }

  Future<void> toggle(bool value) async {
    state = AsyncValue.data(value);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_syncEnabledKey, value);
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:shared_preferences/shared_preferences.dart';

part 'sync_enabled_provider.g.dart';

const String _syncEnabledKey = 'sync_enabled';

@riverpod
Future<bool> loadSyncEnabled(Ref ref) async {
  final prefs = await SharedPreferences.getInstance();
  return prefs.getBool(_syncEnabledKey) ?? true;
}

@riverpod
class SyncEnabled extends _$SyncEnabled {
  @override
  bool build() {
    final asyncValue = ref.read(loadSyncEnabledProvider);
    return asyncValue.when(
      data: (enabled) => enabled,
      loading: () => true,
      error: (_, __) => true,
    );
  }

  Future<void> toggle(bool value) async {
    state = value;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_syncEnabledKey, value);
  }
}

import 'package:riverpod_annotation/riverpod_annotation.dart';

part 'sync_enabled_provider.g.dart';

@riverpod
class SyncEnabled extends _$SyncEnabled {
  @override
  bool build() {
    return false;
  }

  void toggle(bool value) {
    state = value;
  }
}

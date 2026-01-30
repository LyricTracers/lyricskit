// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_enabled_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(SyncEnabled)
final syncEnabledProvider = SyncEnabledProvider._();

final class SyncEnabledProvider extends $NotifierProvider<SyncEnabled, bool> {
  SyncEnabledProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'syncEnabledProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$syncEnabledHash();

  @$internal
  @override
  SyncEnabled create() => SyncEnabled();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(bool value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<bool>(value),
    );
  }
}

String _$syncEnabledHash() => r'e226a2e29e01f5db95f2b7c286ea29bf539f2009';

abstract class _$SyncEnabled extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<bool, bool>,
              bool,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'sync_enabled_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(loadSyncEnabled)
final loadSyncEnabledProvider = LoadSyncEnabledProvider._();

final class LoadSyncEnabledProvider
    extends $FunctionalProvider<AsyncValue<bool>, bool, FutureOr<bool>>
    with $FutureModifier<bool>, $FutureProvider<bool> {
  LoadSyncEnabledProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'loadSyncEnabledProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$loadSyncEnabledHash();

  @$internal
  @override
  $FutureProviderElement<bool> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<bool> create(Ref ref) {
    return loadSyncEnabled(ref);
  }
}

String _$loadSyncEnabledHash() => r'd6bd655e90f3d16dfce105bfe52c3afd42925ba5';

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

String _$syncEnabledHash() => r'd69667c60ecad213631e779fbf64d523686636b5';

abstract class _$SyncEnabled extends $Notifier<bool> {
  bool build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<bool, bool>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<bool, bool>, bool, Object?, Object?>;
    element.handleCreate(ref, build);
  }
}

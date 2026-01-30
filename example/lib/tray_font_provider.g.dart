// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tray_font_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(loadTrayFontSize)
final loadTrayFontSizeProvider = LoadTrayFontSizeProvider._();

final class LoadTrayFontSizeProvider
    extends $FunctionalProvider<AsyncValue<double>, double, FutureOr<double>>
    with $FutureModifier<double>, $FutureProvider<double> {
  LoadTrayFontSizeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'loadTrayFontSizeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$loadTrayFontSizeHash();

  @$internal
  @override
  $FutureProviderElement<double> $createElement($ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<double> create(Ref ref) {
    return loadTrayFontSize(ref);
  }
}

String _$loadTrayFontSizeHash() => r'8649efdefcbc14fa33f222050234ead2b6c1e959';

@ProviderFor(TrayFontSize)
final trayFontSizeProvider = TrayFontSizeProvider._();

final class TrayFontSizeProvider
    extends $NotifierProvider<TrayFontSize, double> {
  TrayFontSizeProvider._()
    : super(
        from: null,
        argument: null,
        retry: null,
        name: r'trayFontSizeProvider',
        isAutoDispose: true,
        dependencies: null,
        $allTransitiveDependencies: null,
      );

  @override
  String debugGetCreateSourceHash() => _$trayFontSizeHash();

  @$internal
  @override
  TrayFontSize create() => TrayFontSize();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(double value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<double>(value),
    );
  }
}

String _$trayFontSizeHash() => r'a0f7510056d9226b50782634be68ed5c84bc0eb8';

abstract class _$TrayFontSize extends $Notifier<double> {
  double build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<double, double>;
    final element =
        ref.element
            as $ClassProviderElement<
              AnyNotifier<double, double>,
              double,
              Object?,
              Object?
            >;
    element.handleCreate(ref, build);
  }
}

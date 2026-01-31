// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'tray_font_provider.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(TrayFontSize)
final trayFontSizeProvider = TrayFontSizeProvider._();

final class TrayFontSizeProvider
    extends $AsyncNotifierProvider<TrayFontSize, double> {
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
}

String _$trayFontSizeHash() => r'2f23646e71a57a3d805ec8d959183f40aaa9f682';

abstract class _$TrayFontSize extends $AsyncNotifier<double> {
  FutureOr<double> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<double>, double>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<double>, double>,
        AsyncValue<double>,
        Object?,
        Object?>;
    element.handleCreate(ref, build);
  }
}

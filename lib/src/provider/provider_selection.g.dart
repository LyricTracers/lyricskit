// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'provider_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LyricsProviderSelection)
final lyricsProviderSelectionProvider = LyricsProviderSelectionProvider._();

final class LyricsProviderSelectionProvider
    extends $NotifierProvider<LyricsProviderSelection, Set<LyricsProvider>> {
  LyricsProviderSelectionProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'lyricsProviderSelectionProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$lyricsProviderSelectionHash();

  @$internal
  @override
  LyricsProviderSelection create() => LyricsProviderSelection();

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(Set<LyricsProvider> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<LyricsProvider>>(value),
    );
  }
}

String _$lyricsProviderSelectionHash() =>
    r'c047dd46addffa7d07b92cab383e29a23bb08652';

abstract class _$LyricsProviderSelection
    extends $Notifier<Set<LyricsProvider>> {
  Set<LyricsProvider> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<Set<LyricsProvider>, Set<LyricsProvider>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<Set<LyricsProvider>, Set<LyricsProvider>>,
        Set<LyricsProvider>,
        Object?,
        Object?>;
    element.handleCreate(ref, build);
  }
}

// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_provider_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(loadLyricsProviderSelection)
final loadLyricsProviderSelectionProvider =
    LoadLyricsProviderSelectionProvider._();

final class LoadLyricsProviderSelectionProvider extends $FunctionalProvider<
        AsyncValue<Set<LyricsProviderType>>,
        Set<LyricsProviderType>,
        FutureOr<Set<LyricsProviderType>>>
    with
        $FutureModifier<Set<LyricsProviderType>>,
        $FutureProvider<Set<LyricsProviderType>> {
  LoadLyricsProviderSelectionProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'loadLyricsProviderSelectionProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$loadLyricsProviderSelectionHash();

  @$internal
  @override
  $FutureProviderElement<Set<LyricsProviderType>> $createElement(
          $ProviderPointer pointer) =>
      $FutureProviderElement(pointer);

  @override
  FutureOr<Set<LyricsProviderType>> create(Ref ref) {
    return loadLyricsProviderSelection(ref);
  }
}

String _$loadLyricsProviderSelectionHash() =>
    r'd643d59df17a9c0285d36914b90a93dd042b7c64';

@ProviderFor(LyricsProviderSelection)
final lyricsProviderSelectionProvider = LyricsProviderSelectionProvider._();

final class LyricsProviderSelectionProvider extends $NotifierProvider<
    LyricsProviderSelection, Set<LyricsProviderType>> {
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
  Override overrideWithValue(Set<LyricsProviderType> value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<Set<LyricsProviderType>>(value),
    );
  }
}

String _$lyricsProviderSelectionHash() =>
    r'babdac4b71aedeadc4a4cf65098cc1325a0a3559';

abstract class _$LyricsProviderSelection
    extends $Notifier<Set<LyricsProviderType>> {
  Set<LyricsProviderType> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref =
        this.ref as $Ref<Set<LyricsProviderType>, Set<LyricsProviderType>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<Set<LyricsProviderType>, Set<LyricsProviderType>>,
        Set<LyricsProviderType>,
        Object?,
        Object?>;
    element.handleCreate(ref, build);
  }
}

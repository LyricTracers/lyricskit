// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_provider_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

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
    r'1ba2bd172a8cbede125e58994df68fc6d90ae68d';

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

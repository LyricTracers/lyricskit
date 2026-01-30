// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_provider_selection.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LyricsProviderSelection)
final lyricsProviderSelectionProvider = LyricsProviderSelectionProvider._();

final class LyricsProviderSelectionProvider extends $AsyncNotifierProvider<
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
}

String _$lyricsProviderSelectionHash() =>
    r'3aa8046a6d75a7694780f531962f465e9b427601';

abstract class _$LyricsProviderSelection
    extends $AsyncNotifier<Set<LyricsProviderType>> {
  FutureOr<Set<LyricsProviderType>> build();
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref
        as $Ref<AsyncValue<Set<LyricsProviderType>>, Set<LyricsProviderType>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<Set<LyricsProviderType>>,
            Set<LyricsProviderType>>,
        AsyncValue<Set<LyricsProviderType>>,
        Object?,
        Object?>;
    element.handleCreate(ref, build);
  }
}

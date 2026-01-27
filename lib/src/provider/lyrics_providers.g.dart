// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(LyricsSearch)
final lyricsSearchProvider = LyricsSearchFamily._();

final class LyricsSearchProvider
    extends $AsyncNotifierProvider<LyricsSearch, List<Lyrics>> {
  LyricsSearchProvider._(
      {required LyricsSearchFamily super.from,
      required LyricsSearchRequest super.argument})
      : super(
          retry: null,
          name: r'lyricsSearchProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$lyricsSearchHash();

  @override
  String toString() {
    return r'lyricsSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  LyricsSearch create() => LyricsSearch();

  @override
  bool operator ==(Object other) {
    return other is LyricsSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$lyricsSearchHash() => r'512ee685fe37e5337a29863674192db1d7851f5a';

final class LyricsSearchFamily extends $Family
    with
        $ClassFamilyOverride<LyricsSearch, AsyncValue<List<Lyrics>>,
            List<Lyrics>, FutureOr<List<Lyrics>>, LyricsSearchRequest> {
  LyricsSearchFamily._()
      : super(
          retry: null,
          name: r'lyricsSearchProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  LyricsSearchProvider call(
    LyricsSearchRequest request,
  ) =>
      LyricsSearchProvider._(argument: request, from: this);

  @override
  String toString() => r'lyricsSearchProvider';
}

abstract class _$LyricsSearch extends $AsyncNotifier<List<Lyrics>> {
  late final _$args = ref.$arg as LyricsSearchRequest;
  LyricsSearchRequest get request => _$args;

  FutureOr<List<Lyrics>> build(
    LyricsSearchRequest request,
  );
  @$mustCallSuper
  @override
  void runBuild() {
    final ref = this.ref as $Ref<AsyncValue<List<Lyrics>>, List<Lyrics>>;
    final element = ref.element as $ClassProviderElement<
        AnyNotifier<AsyncValue<List<Lyrics>>, List<Lyrics>>,
        AsyncValue<List<Lyrics>>,
        Object?,
        Object?>;
    element.handleCreate(
        ref,
        () => build(
              _$args,
            ));
  }
}

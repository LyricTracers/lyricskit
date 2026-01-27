// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'lyrics_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(CombinedSearch)
final combinedSearchProvider = CombinedSearchFamily._();

final class CombinedSearchProvider
    extends $AsyncNotifierProvider<CombinedSearch, List<Lyrics>> {
  CombinedSearchProvider._(
      {required CombinedSearchFamily super.from,
      required LyricsSearchRequest super.argument})
      : super(
          retry: null,
          name: r'combinedSearchProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$combinedSearchHash();

  @override
  String toString() {
    return r'combinedSearchProvider'
        ''
        '($argument)';
  }

  @$internal
  @override
  CombinedSearch create() => CombinedSearch();

  @override
  bool operator ==(Object other) {
    return other is CombinedSearchProvider && other.argument == argument;
  }

  @override
  int get hashCode {
    return argument.hashCode;
  }
}

String _$combinedSearchHash() => r'46609e754a03ee2053d17c12ac50e6a964f952bc';

final class CombinedSearchFamily extends $Family
    with
        $ClassFamilyOverride<CombinedSearch, AsyncValue<List<Lyrics>>,
            List<Lyrics>, FutureOr<List<Lyrics>>, LyricsSearchRequest> {
  CombinedSearchFamily._()
      : super(
          retry: null,
          name: r'combinedSearchProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  CombinedSearchProvider call(
    LyricsSearchRequest request,
  ) =>
      CombinedSearchProvider._(argument: request, from: this);

  @override
  String toString() => r'combinedSearchProvider';
}

abstract class _$CombinedSearch extends $AsyncNotifier<List<Lyrics>> {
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

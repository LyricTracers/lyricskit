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
      required (
        SearchTerm, {
        bool sorted,
        Set<LyricsProviderType>? baseProviderType,
      })
          super.argument})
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
        '$argument';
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

String _$combinedSearchHash() => r'50b2872114c9de98aa8cd8a584a04498541eee8d';

final class CombinedSearchFamily extends $Family
    with
        $ClassFamilyOverride<
            CombinedSearch,
            AsyncValue<List<Lyrics>>,
            List<Lyrics>,
            FutureOr<List<Lyrics>>,
            (
              SearchTerm, {
              bool sorted,
              Set<LyricsProviderType>? baseProviderType,
            })> {
  CombinedSearchFamily._()
      : super(
          retry: null,
          name: r'combinedSearchProvider',
          dependencies: null,
          $allTransitiveDependencies: null,
          isAutoDispose: true,
        );

  CombinedSearchProvider call(
    SearchTerm request, {
    bool sorted = false,
    Set<LyricsProviderType>? baseProviderType,
  }) =>
      CombinedSearchProvider._(argument: (
        request,
        sorted: sorted,
        baseProviderType: baseProviderType,
      ), from: this);

  @override
  String toString() => r'combinedSearchProvider';
}

abstract class _$CombinedSearch extends $AsyncNotifier<List<Lyrics>> {
  late final _$args = ref.$arg as (
    SearchTerm, {
    bool sorted,
    Set<LyricsProviderType>? baseProviderType,
  });
  SearchTerm get request => _$args.$1;
  bool get sorted => _$args.sorted;
  Set<LyricsProviderType>? get baseProviderType => _$args.baseProviderType;

  FutureOr<List<Lyrics>> build(
    SearchTerm request, {
    bool sorted = false,
    Set<LyricsProviderType>? baseProviderType,
  });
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
              _$args.$1,
              sorted: _$args.sorted,
              baseProviderType: _$args.baseProviderType,
            ));
  }
}

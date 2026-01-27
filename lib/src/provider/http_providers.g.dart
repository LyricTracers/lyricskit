// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'http_providers.dart';

// **************************************************************************
// RiverpodGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// ignore_for_file: type=lint, type=warning

@ProviderFor(httpClient)
final httpClientProvider = HttpClientProvider._();

final class HttpClientProvider extends $FunctionalProvider<HttpClientWrapper,
    HttpClientWrapper, HttpClientWrapper> with $Provider<HttpClientWrapper> {
  HttpClientProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'httpClientProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$httpClientHash();

  @$internal
  @override
  $ProviderElement<HttpClientWrapper> $createElement(
          $ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  HttpClientWrapper create(Ref ref) {
    return httpClient(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(HttpClientWrapper value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<HttpClientWrapper>(value),
    );
  }
}

String _$httpClientHash() => r'a8bd6f62e9b28862cecc6734d7d18689484d7861';

@ProviderFor(netEaseProvider)
final netEaseProviderProvider = NetEaseProviderProvider._();

final class NetEaseProviderProvider extends $FunctionalProvider<NetEaseProvider,
    NetEaseProvider, NetEaseProvider> with $Provider<NetEaseProvider> {
  NetEaseProviderProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'netEaseProviderProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$netEaseProviderHash();

  @$internal
  @override
  $ProviderElement<NetEaseProvider> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  NetEaseProvider create(Ref ref) {
    return netEaseProvider(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(NetEaseProvider value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<NetEaseProvider>(value),
    );
  }
}

String _$netEaseProviderHash() => r'3c808773e96ff95d3c85de1e9807e8c1fd736c5c';

@ProviderFor(qqMusicProvider)
final qqMusicProviderProvider = QqMusicProviderProvider._();

final class QqMusicProviderProvider extends $FunctionalProvider<QQMusicProvider,
    QQMusicProvider, QQMusicProvider> with $Provider<QQMusicProvider> {
  QqMusicProviderProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'qqMusicProviderProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$qqMusicProviderHash();

  @$internal
  @override
  $ProviderElement<QQMusicProvider> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  QQMusicProvider create(Ref ref) {
    return qqMusicProvider(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(QQMusicProvider value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<QQMusicProvider>(value),
    );
  }
}

String _$qqMusicProviderHash() => r'7a7fe5b32df5da6ec1035e0da79265630b3d54f2';

@ProviderFor(kugouProvider)
final kugouProviderProvider = KugouProviderProvider._();

final class KugouProviderProvider
    extends $FunctionalProvider<KugouProvider, KugouProvider, KugouProvider>
    with $Provider<KugouProvider> {
  KugouProviderProvider._()
      : super(
          from: null,
          argument: null,
          retry: null,
          name: r'kugouProviderProvider',
          isAutoDispose: true,
          dependencies: null,
          $allTransitiveDependencies: null,
        );

  @override
  String debugGetCreateSourceHash() => _$kugouProviderHash();

  @$internal
  @override
  $ProviderElement<KugouProvider> $createElement($ProviderPointer pointer) =>
      $ProviderElement(pointer);

  @override
  KugouProvider create(Ref ref) {
    return kugouProvider(ref);
  }

  /// {@macro riverpod.override_with_value}
  Override overrideWithValue(KugouProvider value) {
    return $ProviderOverride(
      origin: this,
      providerOverride: $SyncValueProvider<KugouProvider>(value),
    );
  }
}

String _$kugouProviderHash() => r'c7365b57ee26e9ead4f06855798fc29d2e993874';

import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:rhttp/rhttp.dart';
import '../http/http_client_wrapper.dart';
import 'netease_provider.dart';
import 'qqmusic_provider_v1.dart';
import 'qqmusic_provider_v2.dart';
import 'qqmusic_provider_v3.dart';
import 'qqmusic_provider_v4.dart';
import 'kugou_provider.dart';
import 'kugou_provider_v2.dart';

part 'http_providers.g.dart';

@riverpod
HttpClientWrapper httpClient(Ref ref) {
  return HttpClientWrapper(
    settings: const ClientSettings(
      timeoutSettings: TimeoutSettings(
        timeout: Duration(seconds: 30),
        connectTimeout: Duration(seconds: 10),
      ),
    ),
  );
}

@riverpod
NetEaseProvider netEaseProvider(Ref ref) {
  return NetEaseProvider(httpClient: ref.read(httpClientProvider));
}

@riverpod
QQMusicProviderV1 qqMusicProviderV1(Ref ref) {
  return QQMusicProviderV1(httpClient: ref.read(httpClientProvider));
}

@riverpod
QQMusicProviderV2 qqMusicProviderV2(Ref ref) {
  return QQMusicProviderV2(httpClient: ref.read(httpClientProvider));
}

@riverpod
QQMusicProviderV3 qqMusicProviderV3(Ref ref) {
  return QQMusicProviderV3(httpClient: ref.read(httpClientProvider));
}

@riverpod
QQMusicProviderV4 qqMusicProviderV4(Ref ref) {
  return QQMusicProviderV4(httpClient: ref.read(httpClientProvider));
}

@riverpod
KugouProvider kugouProvider(Ref ref) {
  return KugouProvider(httpClient: ref.read(httpClientProvider));
}

@riverpod
KugouProviderV2 kugouProviderV2(Ref ref) {
  return KugouProviderV2(httpClient: ref.read(httpClientProvider));
}

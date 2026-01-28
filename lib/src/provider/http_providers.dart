import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../http/http_client_wrapper.dart';
import 'netease_provider.dart';
import 'qqmusic_provider.dart';
import 'kugou_provider.dart';
import 'kugou_provider2.dart';

part 'http_providers.g.dart';

@riverpod
HttpClientWrapper httpClient(Ref ref) {
  return HttpClientWrapper();
}

@riverpod
NetEaseProvider netEaseProvider(Ref ref) {
  return NetEaseProvider(httpClient: ref.read(httpClientProvider));
}

@riverpod
QQMusicProvider qqMusicProvider(Ref ref) {
  return QQMusicProvider(httpClient: ref.read(httpClientProvider));
}

@riverpod
KugouProvider kugouProvider(Ref ref) {
  return KugouProvider(httpClient: ref.read(httpClientProvider));
}

@riverpod
KugouProviderV2 kugouProviderV2(Ref ref) {
  return KugouProviderV2(httpClient: ref.read(httpClientProvider));
}

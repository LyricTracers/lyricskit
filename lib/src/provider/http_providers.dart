import 'package:riverpod_annotation/riverpod_annotation.dart';
import '../http/http_client_wrapper.dart';
import 'netease_provider.dart';

part 'http_providers.g.dart';

@riverpod
HttpClientWrapper httpClient(Ref ref) {
  return HttpClientWrapper();
}

@riverpod
NetEaseProvider netEaseProvider(Ref ref) {
  return NetEaseProvider(httpClient: ref.read(httpClientProvider));
}

import 'package:logger/logger.dart';
import 'package:rhttp/rhttp.dart';

class HttpClientWrapper {
  final RhttpClient _client;

  HttpClientWrapper({
    Interceptor? loggingInterceptor,
    RetryInterceptor? retryInterceptor,
    Logger? logger,
  }) : _client = RhttpClient.createSync(
          interceptors: [
            if (loggingInterceptor != null) loggingInterceptor,
            retryInterceptor ?? _createDefaultRetryInterceptor(logger),
          ],
        );

  static RetryInterceptor _createDefaultRetryInterceptor(Logger? logger) {
    return RetryInterceptor(
      maxRetries: 3,
      delay: (attempt) => Duration(milliseconds: 500 * (attempt + 1)),
      beforeRetry: (attempt, request, response, exception) async {
        logger?.w('Retrying $attempt count, error: $exception');
        return request;
      },
    );
  }

  Future<HttpTextResponse> get(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.getText(
      url,
      query: query,
      queryRaw: queryRaw,
      headers: headers,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  Future<HttpTextResponse> post(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    HttpBody? body,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.post(
      url,
      query: query,
      queryRaw: queryRaw,
      headers: headers,
      body: body,
      cancelToken: cancelToken,
      onSendProgress: onSendProgress,
      onReceiveProgress: onReceiveProgress,
    );
  }

  void dispose() {
    _client.dispose();
  }
}

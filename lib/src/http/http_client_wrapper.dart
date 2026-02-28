import 'package:rhttp/rhttp.dart';

class HttpClientWrapper {
  final RhttpClient _client;

  HttpClientWrapper({
    Interceptor? loggingInterceptor,
    RetryInterceptor? retryInterceptor,
    ClientSettings? settings,
  }) : _client = RhttpClient.createSync(
          settings: settings,
          interceptors: [
            if (loggingInterceptor != null) loggingInterceptor,
            retryInterceptor ?? _createDefaultRetryInterceptor(),
          ],
        );

  static RetryInterceptor _createDefaultRetryInterceptor() {
    return RetryInterceptor(
      maxRetries: 3,
      delay: (attempt) => Duration(milliseconds: 500 * (attempt + 1)),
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

  Future<HttpTextResponse> getText(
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

  Future<HttpBytesResponse> getBytes(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.getBytes(
      url,
      query: query,
      queryRaw: queryRaw,
      headers: headers,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  Future<HttpStreamResponse> getStream(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.getStream(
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

  Future<HttpTextResponse> put(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    HttpBody? body,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.put(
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

  Future<HttpTextResponse> delete(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    HttpBody? body,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.delete(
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

  Future<HttpTextResponse> patch(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    HttpBody? body,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.patch(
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

  Future<HttpTextResponse> head(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    CancelToken? cancelToken,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.head(
      url,
      query: query,
      queryRaw: queryRaw,
      headers: headers,
      cancelToken: cancelToken,
      onReceiveProgress: onReceiveProgress,
    );
  }

  Future<HttpTextResponse> options(
    String url, {
    Map<String, String>? query,
    List<(String, String)>? queryRaw,
    HttpHeaders? headers,
    HttpBody? body,
    CancelToken? cancelToken,
    ProgressCallback? onSendProgress,
    ProgressCallback? onReceiveProgress,
  }) {
    return _client.options(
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

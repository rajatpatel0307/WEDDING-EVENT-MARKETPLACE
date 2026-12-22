import 'package:dio/dio.dart';

import 'package:event_app/app/config/app_config.dart';

import '../errors/api_exception.dart';
import '../logging/app_logger.dart';

class ApiClient {
  ApiClient(AppConfig config, {Dio? dio})
    : dio =
          dio ??
          Dio(
            BaseOptions(
              baseUrl: config.baseUrl,
              connectTimeout: const Duration(seconds: 10),
              receiveTimeout: const Duration(seconds: 20),
              sendTimeout: const Duration(seconds: 10),
              contentType: Headers.jsonContentType,
              responseType: ResponseType.json,
              headers: {'Accept': 'application/json'},
            ),
          ) {
    // Deliberately log only the method and status. No URL, IDs, search text,
    // headers, cookies, tokens or bodies can leak into development logs.
    final logger = AppLogger(config.logLevel);
    this.dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (o, h) {
          logger.request(o.method);
          h.next(o);
        },
        onResponse: (r, h) {
          logger.response(r.statusCode);
          h.next(r);
        },
        onError: (e, h) {
          logger.error(e.type.name, e.response?.statusCode);
          h.next(e);
        },
      ),
    );
    // Cookie headers must never follow an automatic redirect to another host.
    this.dio.options.followRedirects = false;
  }
  final Dio dio;

  Future<Object?> get(
    String path, {
    Map<String, Object?>? query,
    CancelToken? cancelToken,
    bool retrySafe = true,
  }) async {
    for (var attempt = 0; ; attempt++) {
      try {
        final response = await dio.get<Object?>(
          path,
          queryParameters: query,
          cancelToken: cancelToken,
        );
        final body = response.data;
        if (body is! Map<String, dynamic> ||
            body['success'] != true ||
            !body.containsKey('data')) {
          throw const ApiException(
            ApiErrorKind.invalidResponse,
            'The server returned an unexpected response.',
          );
        }
        return body['data'];
      } on DioException catch (error) {
        // One retry on transient GET failures only. Detail GET records view
        // metrics on the server, so callers explicitly disable its retry.
        final transient =
            error.type == DioExceptionType.connectionError ||
            error.type == DioExceptionType.connectionTimeout ||
            [502, 503, 504].contains(error.response?.statusCode);
        if (retrySafe &&
            attempt == 0 &&
            transient &&
            !(cancelToken?.isCancelled ?? false)) {
          await Future<void>.delayed(const Duration(milliseconds: 350));
          continue;
        }
        throw ApiException.fromDio(error);
      }
    }
  }
}

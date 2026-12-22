import 'dart:typed_data';

import 'package:dio/dio.dart';

import '../utils/request_cancellation.dart';
import 'api_client.dart';
import '../errors/customer_failure.dart';
export '../errors/customer_failure.dart';

/// Customer REST uses the same HttpOnly-cookie session as website GraphQL.
/// Unsafe requests are never automatically replayed, including after refresh.
enum RestArea { customer, vendor, media }

class CustomerApiClient {
  CustomerApiClient(
    this.api, {
    required this.webOrigin,
    required this.refresh,
    this.communicationRole,
  });
  final ApiClient api;
  final String webOrigin;
  final Future<bool> Function() refresh;
  final String Function()? communicationRole;

  /// Draft media is authenticated and kept in memory rather than an image
  /// library's public disk cache. The same scoped session and GET renewal apply.
  Future<Uint8List> mediaBytes(
    String id,
    RequestCancellation cancellation,
  ) async {
    if (!RegExp(r'^[a-fA-F0-9-]{36}$').hasMatch(id)) {
      throw const FormatException('Invalid media ID.');
    }
    final token = CancelToken();
    cancellation.onCancel(() => token.cancel());
    for (var attempt = 0; ; attempt++) {
      try {
        final response = await api.dio.get<ResponseBody>(
          '/api/media/$id/content',
          cancelToken: token,
          options: Options(responseType: ResponseType.stream),
        );
        final mime = response.headers.value('content-type')?.split(';').first;
        if (!['image/png', 'image/jpeg', 'image/webp'].contains(mime)) {
          throw const FormatException('Unexpected image type.');
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in response.data!.stream) {
          if (bytes.length + chunk.length > 10 * 1024 * 1024) {
            token.cancel();
            throw const FormatException('Image exceeds size limit.');
          }
          bytes.add(chunk);
        }
        return bytes.takeBytes();
      } on DioException catch (e) {
        if (e.response?.statusCode == 401 &&
            attempt == 0 &&
            await refresh() &&
            !token.isCancelled) {
          continue;
        }
        throw const CustomerFailure('Unable to load this image.');
      }
    }
  }

  Future<Object?> request(
    String path, {
    String method = 'GET',
    Map<String, Object?>? body,
    Map<String, Object?>? query,
    RequestCancellation? cancellation,
    bool public = false,
    bool communication = false,
    RestArea area = RestArea.customer,
    void Function(int sent, int total)? onSendProgress,
  }) async {
    if (!path.startsWith('/') || path.startsWith('//') || path.contains('..')) {
      throw const CustomerFailure('Invalid request.', status: 400);
    }
    final token = CancelToken();
    cancellation?.onCancel(() => token.cancel());
    for (var attempt = 0; ; attempt++) {
      try {
        final response = await api.dio.request<Object?>(
          '${public
              ? '/api/marketplace'
              : communication
              ? '/api/communication'
              : switch (area) {
                  RestArea.customer => '/api/customer',
                  RestArea.vendor => '/api/vendor',
                  RestArea.media => '/api',
                }}$path',
          data: body,
          queryParameters: query,
          cancelToken: token,
          onSendProgress: onSendProgress,
          options: Options(
            method: method,
            headers: public
                ? null
                : {
                    'Origin': webOrigin,
                    if (communication) ...{
                      'X-Communication-Request': '1',
                      'X-Communication-Role':
                          communicationRole?.call() ?? 'Customer',
                    } else
                      switch (area) {
                        RestArea.customer => 'X-Customer-Request',
                        RestArea.vendor => 'X-Vendor-Request',
                        RestArea.media => 'X-Media-Request',
                      }: '1',
                  },
          ),
        );
        final data = response.data;
        if (data is! Map<String, dynamic> || data['success'] != true) {
          throw CustomerFailure(
            'The server response could not be verified. Refresh your records before continuing.',
            unknown: method != 'GET',
          );
        }
        return data.containsKey('data') ? data['data'] : data;
      } on DioException catch (error) {
        if (CancelToken.isCancel(error)) rethrow;
        final status = error.response?.statusCode;
        if (status == 401 && attempt == 0 && !public) {
          final renewed = await refresh();
          if (renewed && method == 'GET' && !token.isCancelled) continue;
          throw CustomerFailure(
            renewed
                ? 'Your session was renewed. Review your details and submit again.'
                : 'Your session expired. Sign in again.',
            status: 401,
          );
        }
        final unknown = method != 'GET' && (status == null || status >= 500);
        final data = error.response?.data;
        final serverMessage =
            status != null && status < 500 && data is Map<String, dynamic>
            ? data['message'] as String?
            : null;
        throw CustomerFailure(
          serverMessage ??
              (unknown
                  ? 'The result is unknown. Check your records before trying again.'
                  : status == 429
                  ? 'Too many requests. Please wait and try again.'
                  : 'Unable to load your workspace. Please try again.'),
          status: status,
          unknown: unknown,
        );
      }
    }
  }
}

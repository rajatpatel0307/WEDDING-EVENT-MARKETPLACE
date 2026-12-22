import 'package:dio/dio.dart';

import '../errors/api_exception.dart';
import '../utils/request_cancellation.dart';
import 'api_client.dart';
import 'graphql_failure.dart';

/// GraphQL shares REST's Dio transport, deadlines and redacted logs.
class GraphqlApiClient {
  const GraphqlApiClient(this.api, this.endpoint);
  final ApiClient api;
  final String endpoint;

  Future<Map<String, dynamic>> query(
    String document, {
    required Map<String, Object?> variables,
    required RequestCancellation cancellation,
    bool authOperation = false,
  }) async {
    final token = CancelToken();
    cancellation.onCancel(() => token.cancel('Query disposed'));
    try {
      final response = await api.dio.post<Object?>(
        endpoint,
        data: {'query': document, 'variables': variables},
        options: Options(headers: {'Apollo-Require-Preflight': 'true'}),
        cancelToken: token,
      );
      final body = response.data;
      if (authOperation &&
          body is Map<String, dynamic> &&
          body['errors'] is List &&
          (body['errors'] as List).isNotEmpty) {
        final first = (body['errors'] as List).first;
        if (first is Map<String, dynamic>) {
          final extensions = first['extensions'];
          final code = extensions is Map<String, dynamic>
              ? extensions['code'] as String?
              : null;
          const allowed = {
            'BAD_USER_INPUT',
            'UNAUTHENTICATED',
            'FORBIDDEN',
            'EMAIL_UNVERIFIED',
            'RATE_LIMITED',
          };
          throw GraphqlFailure(
            code ?? 'UNKNOWN',
            allowed.contains(code)
                ? first['message'] as String? ?? 'Please check your entries.'
                : 'Unable to complete the request. Please try again.',
          );
        }
      }
      if (body is! Map<String, dynamic> ||
          (body['errors'] != null &&
              (body['errors'] is! List ||
                  (body['errors'] as List).isNotEmpty)) ||
          body['data'] is! Map<String, dynamic>) {
        throw const ApiException(
          ApiErrorKind.invalidResponse,
          'Featured collections are temporarily unavailable. Please try again.',
        );
      }
      return body['data'] as Map<String, dynamic>;
    } on DioException catch (error) {
      throw ApiException.fromDio(error);
    }
  }
}

import 'package:dio/dio.dart';

enum ApiErrorKind {
  offline,
  timeout,
  unavailable,
  invalidResponse,
  badRequest,
  unauthenticated,
  forbidden,
  notFound,
  rateLimited,
  server,
  cancelled,
}

class ApiException implements Exception {
  const ApiException(this.kind, this.message, {this.statusCode});
  final ApiErrorKind kind;
  final String message;
  final int? statusCode;

  factory ApiException.fromDio(DioException error) {
    final code = error.response?.statusCode;
    final kind = switch (code) {
      400 || 422 => ApiErrorKind.badRequest,
      401 => ApiErrorKind.unauthenticated,
      403 => ApiErrorKind.forbidden,
      404 => ApiErrorKind.notFound,
      429 => ApiErrorKind.rateLimited,
      int status when status >= 500 => ApiErrorKind.server,
      _ => switch (error.type) {
        DioExceptionType.connectionTimeout ||
        DioExceptionType.receiveTimeout ||
        DioExceptionType.sendTimeout => ApiErrorKind.timeout,
        DioExceptionType.connectionError => ApiErrorKind.offline,
        DioExceptionType.cancel => ApiErrorKind.cancelled,
        _ => ApiErrorKind.unavailable,
      },
    };
    return ApiException(kind, switch (kind) {
      ApiErrorKind.offline =>
        'Cannot reach MarryNest. Check your connection and try again.',
      ApiErrorKind.timeout => 'The connection took too long. Please try again.',
      ApiErrorKind.badRequest => 'Please check your search or filter choices.',
      ApiErrorKind.unauthenticated => 'Please sign in to continue.',
      ApiErrorKind.forbidden =>
        'Your account does not have access to this feature.',
      ApiErrorKind.notFound => 'This listing is no longer available.',
      ApiErrorKind.rateLimited =>
        'Too many requests. Wait a moment before trying again.',
      ApiErrorKind.server =>
        'The marketplace is temporarily unavailable. Please try again.',
      ApiErrorKind.cancelled => 'Request cancelled.',
      _ => 'Unable to load the marketplace. Please try again.',
    }, statusCode: code);
  }
  @override
  String toString() => message;
}

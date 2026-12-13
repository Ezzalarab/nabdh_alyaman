import 'package:dio/dio.dart';

import '../error/failures.dart';

/// Maps API error JSON and transport errors to [Failure].
Failure mapDioExceptionToFailure(DioException e) {
  if (e.type == DioExceptionType.connectionTimeout ||
      e.type == DioExceptionType.sendTimeout ||
      e.type == DioExceptionType.receiveTimeout ||
      e.type == DioExceptionType.connectionError) {
    return NetworkFailure();
  }

  final response = e.response;
  if (response == null) {
    if (e.type == DioExceptionType.cancel) {
      return UnknownFailure();
    }
    return NetworkFailure();
  }

  final status = response.statusCode ?? 0;
  final data = response.data;
  String? message;
  String? code;
  String? claim;
  if (data is Map) {
    message = _readMessage(data['message']);
    code = data['code']?.toString();
    claim = data['claim']?.toString();
  }

  switch (status) {
    case 400:
    case 422:
      return ValidationFailure(message: message);
    case 401:
      return UnauthorizedFailure(message: message);
    case 403:
      return ForbiddenFailure(message: message, apiCode: code, claim: claim);
    case 404:
      return NotFoundFailure(message: message);
    case 409:
      return ConflictFailure(message: message, apiCode: code, claim: claim);
    case 429:
      final retryAfter = response.headers.value('retry-after');
      final seconds = retryAfter != null ? int.tryParse(retryAfter) : null;
      return ThrottledFailure(message: message, retryAfterSeconds: seconds);
    default:
      if (status >= 500) {
        return ServerFailure();
      }
      if (status >= 400) {
        return ApiFailure(statusCode: status, message: message);
      }
      return UnknownFailure();
  }
}

/// Backend `message` is a string, or a list of strings for validation errors.
String? _readMessage(dynamic raw) {
  if (raw is String) return raw.isEmpty ? null : raw;
  if (raw is List) {
    final parts = raw.map((e) => e.toString()).where((e) => e.isNotEmpty);
    return parts.isEmpty ? null : parts.join('\n');
  }
  return null;
}

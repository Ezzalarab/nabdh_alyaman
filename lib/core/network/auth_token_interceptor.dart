import 'package:dio/dio.dart';

import '../../data/datasources/local/session_local_datasource.dart';

/// Adds `Authorization` when an access token is stored.
///
/// A secure-storage failure (seen with some Android keystores) must never
/// hang the request: the call goes out without a token instead.
class AuthTokenInterceptor extends Interceptor {
  AuthTokenInterceptor(this._session);

  final SessionLocalDataSource _session;

  @override
  Future<void> onRequest(
    RequestOptions options,
    RequestInterceptorHandler handler,
  ) async {
    try {
      final token = await _session.getAccessToken();
      if (token != null && token.isNotEmpty) {
        options.headers['Authorization'] = 'Bearer $token';
      }
    } catch (_) {
      // Proceed without a token.
    }
    handler.next(options);
  }
}

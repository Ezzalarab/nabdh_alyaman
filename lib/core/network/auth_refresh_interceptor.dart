import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';

import '../auth/auth_response_parser.dart';
import '../config/app_config.dart';
import '../session/session_lifecycle.dart';
import '../../data/datasources/local/preferences_local_datasource.dart';
import '../../data/datasources/local/session_local_datasource.dart';
import 'api_endpoints.dart';
import 'auth_token_interceptor.dart';
import 'device_id_interceptor.dart';

/// Marks a request that was already retried after a token refresh, so a
/// second 401 is passed through instead of looping.
const String kAuthRetriedExtraKey = 'authRetried';

/// Outcome of a refresh attempt.
sealed class _RefreshOutcome {
  const _RefreshOutcome();
}

/// New access token issued.
class _Refreshed extends _RefreshOutcome {
  const _Refreshed(this.accessToken);
  final String accessToken;
}

/// The server rejected the refresh token (or none is stored): the session is over.
class _SessionInvalid extends _RefreshOutcome {
  const _SessionInvalid({required this.hadSession});
  final bool hadSession;
}

/// Network / server trouble: keep the session, surface this error instead.
class _RefreshTransientError extends _RefreshOutcome {
  const _RefreshTransientError(this.error);
  final DioException error;
}

/// Refreshes JWT once on 401 and retries; dedupes concurrent refresh calls.
///
/// Only a definite rejection of the refresh token by the server (400/401/403
/// from `/auth/refresh`) ends the session. Network errors, timeouts and 5xx
/// keep the stored session so a flaky connection never logs the user out.
class AuthRefreshInterceptor extends Interceptor {
  AuthRefreshInterceptor({
    required Dio mainDio,
    required Dio refreshDio,
    required SessionLocalDataSource session,
    required SessionLifecycle lifecycle,
  }) : _dio = mainDio,
       _refreshDio = refreshDio,
       _session = session,
       _lifecycle = lifecycle;

  final Dio _dio;
  final Dio _refreshDio;
  final SessionLocalDataSource _session;
  final SessionLifecycle _lifecycle;

  Future<_RefreshOutcome>? _inFlight;

  static bool _isAuthRefreshExemptPath(String path) {
    return path.contains(ApiEndpoints.authRefresh) ||
        path.contains(ApiEndpoints.authLogin) ||
        path.contains(ApiEndpoints.authRegister) ||
        path.contains(ApiEndpoints.authGoogle);
  }

  @override
  Future<void> onError(
    DioException err,
    ErrorInterceptorHandler handler,
  ) async {
    final options = err.requestOptions;
    if (err.response?.statusCode != 401 ||
        _isAuthRefreshExemptPath(options.path) ||
        options.extra[kAuthRetriedExtraKey] == true) {
      // Wrong password on login, or a second 401 after a fresh token:
      // report the error, never touch the session.
      handler.next(err);
      return;
    }

    final usedToken = _bearerOf(options);
    final stored = await _safeRead(_session.getAccessToken);
    if (stored != null && stored.isNotEmpty && stored != usedToken) {
      // Another request already refreshed while this one was in flight.
      return _retry(err, handler, stored);
    }

    switch (await _refreshOrAwait()) {
      case _Refreshed(:final accessToken):
        return _retry(err, handler, accessToken);
      case _SessionInvalid(:final hadSession):
        if (hadSession) {
          await _safeClear();
          _lifecycle.notifySessionExpired();
        }
        handler.next(err);
      case _RefreshTransientError(:final error):
        handler.next(error);
    }
  }

  Future<void> _retry(
    DioException err,
    ErrorInterceptorHandler handler,
    String accessToken,
  ) async {
    final options = err.requestOptions;
    final data = options.data;
    if (data is FormData) {
      // A FormData body can be sent only once; resend a fresh copy.
      options.data = data.clone();
    }
    options.headers['Authorization'] = 'Bearer $accessToken';
    options.extra[kAuthRetriedExtraKey] = true;
    try {
      final response = await _dio.fetch<dynamic>(options);
      handler.resolve(response);
    } on DioException catch (e) {
      // Timeout, 5xx, 404 … on the retried call: report it, keep the session.
      handler.next(e);
    } catch (e) {
      handler.next(DioException(requestOptions: options, error: e));
    }
  }

  static String? _bearerOf(RequestOptions options) {
    final h = options.headers['Authorization'];
    if (h is String && h.startsWith('Bearer ')) {
      return h.substring(7);
    }
    return null;
  }

  Future<_RefreshOutcome> _refreshOrAwait() {
    final existing = _inFlight;
    if (existing != null) {
      return existing;
    }
    final future = _performRefresh();
    _inFlight = future;
    future.whenComplete(() {
      _inFlight = null;
    });
    return future;
  }

  Future<_RefreshOutcome> _performRefresh() async {
    final refresh = await _safeRead(_session.getRefreshToken);
    if (refresh == null || refresh.isEmpty) {
      return const _SessionInvalid(hadSession: false);
    }
    final Response<Map<String, dynamic>> res;
    try {
      res = await _refreshDio.post<Map<String, dynamic>>(
        ApiEndpoints.authRefresh,
        data: {'refreshToken': refresh},
      );
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      if (status == 400 || status == 401 || status == 403) {
        return const _SessionInvalid(hadSession: true);
      }
      return _RefreshTransientError(e);
    }

    final data = res.data;
    final accessToken = data?['accessToken'];
    if (accessToken is! String || accessToken.isEmpty) {
      return _RefreshTransientError(
        DioException(
          requestOptions: res.requestOptions,
          response: res,
          type: DioExceptionType.badResponse,
          error: 'Refresh response without accessToken',
        ),
      );
    }

    try {
      final parsed = parseAuthTokensResult(
        data!,
        fallbackRefreshToken: refresh,
      );
      await _session.saveTokens(
        accessToken: parsed.accessToken,
        refreshToken: parsed.refreshToken,
      );
      await _session.saveUserMeta(
        userId: parsed.session.userId,
        role: parsed.session.role,
        phone: parsed.session.phone,
        email: parsed.session.email,
        emailMissing: parsed.session.emailMissing,
        emailVerified: parsed.session.emailVerified,
      );
    } catch (e) {
      // `user` missing or malformed: keep the stored profile, save the token.
      if (kDebugMode) {
        debugPrint('AuthRefreshInterceptor: keeping stored user meta ($e)');
      }
      final fromResponse = data!['refreshToken'];
      try {
        await _session.saveTokens(
          accessToken: accessToken,
          refreshToken: (fromResponse is String && fromResponse.isNotEmpty)
              ? fromResponse
              : refresh,
        );
      } catch (_) {
        // Secure storage failed; still use the token for this retry.
      }
    }
    return _Refreshed(accessToken);
  }

  static Future<String?> _safeRead(Future<String?> Function() read) async {
    try {
      return await read();
    } catch (_) {
      return null;
    }
  }

  Future<void> _safeClear() async {
    try {
      await _session.clearSession();
    } catch (_) {}
  }
}

final BaseOptions _baseOptions = BaseOptions(
  connectTimeout: const Duration(seconds: 30),
  receiveTimeout: const Duration(seconds: 30),
  headers: {'Accept': 'application/json'},
  contentType: 'application/json',
);

/// Wires Dio with device id, Bearer token injection, and 401 refresh.
Dio createAppDio({
  required PreferencesLocalDataSource prefs,
  required SessionLocalDataSource session,
  required SessionLifecycle lifecycle,
}) {
  final dio = Dio(_baseOptions.copyWith(baseUrl: AppConfig.apiBaseUrl));

  final refreshDio = Dio(_baseOptions.copyWith(baseUrl: AppConfig.apiBaseUrl));
  refreshDio.interceptors.add(DeviceIdInterceptor(prefs));

  dio.interceptors.addAll([
    DeviceIdInterceptor(prefs),
    AuthTokenInterceptor(session),
    AuthRefreshInterceptor(
      mainDio: dio,
      refreshDio: refreshDio,
      session: session,
      lifecycle: lifecycle,
    ),
  ]);

  if (kDebugMode) {
    dio.interceptors.add(
      LogInterceptor(
        requestBody: false,
        responseBody: false,
        error: true,
        logPrint: (o) => debugPrint(o.toString()),
      ),
    );
  }

  return dio;
}

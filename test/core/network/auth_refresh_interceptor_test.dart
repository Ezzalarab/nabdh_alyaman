import 'dart:async';
import 'dart:convert';
import 'dart:typed_data';

import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/network/api_exception_mapper.dart';
import 'package:nabdh_alyaman/core/network/auth_refresh_interceptor.dart';
import 'package:nabdh_alyaman/core/network/auth_token_interceptor.dart';
import 'package:nabdh_alyaman/core/network/device_id_interceptor.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';

import '../../helpers/fake_preferences.dart';
import '../../helpers/fake_session.dart';

typedef _Handler = FutureOr<ResponseBody> Function(RequestOptions options);

/// Routes every request (main and refresh Dio) to [handler] and records calls.
class _FakeAdapter implements HttpClientAdapter {
  _FakeAdapter(this.handler);

  _Handler handler;
  final List<RequestOptions> calls = [];

  int countPath(String path) => calls.where((c) => c.path == path).length;

  @override
  Future<ResponseBody> fetch(
    RequestOptions options,
    Stream<Uint8List>? requestStream,
    Future<void>? cancelFuture,
  ) async {
    calls.add(options);
    if (requestStream != null) {
      await requestStream.drain<void>();
    }
    return handler(options);
  }

  @override
  void close({bool force = false}) {}
}

ResponseBody _json(int status, Object body) => ResponseBody.fromString(
  jsonEncode(body),
  status,
  headers: {
    Headers.contentTypeHeader: [Headers.jsonContentType],
  },
);

String? _bearer(RequestOptions o) => o.headers['Authorization'] as String?;

const _user = {'id': 7, 'role': 'DONOR', 'phone': '777000000'};

void main() {
  late FakeSession session;
  late SessionLifecycle lifecycle;
  late _FakeAdapter adapter;
  late Dio dio;
  late int expiredCalls;

  setUp(() {
    session = FakeSession(
      accessToken: 'old-access',
      refreshToken: 'refresh-1',
      userId: '7',
      role: 'DONOR',
    );
    lifecycle = SessionLifecycle();
    expiredCalls = 0;
    lifecycle.addSessionExpiredListener(() => expiredCalls++);
    adapter = _FakeAdapter((_) => _json(200, {}));

    final base = BaseOptions(baseUrl: 'https://api.test');
    dio = Dio(base)..httpClientAdapter = adapter;
    final refreshDio = Dio(base)..httpClientAdapter = adapter;
    final prefs = FakePreferences();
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
  });

  /// `/me` answers 401 to the old token and 200 to the new one.
  ResponseBody meWithRefresh(RequestOptions o) {
    if (o.path == '/auth/refresh') {
      return _json(201, {'accessToken': 'new-access', 'user': _user});
    }
    if (_bearer(o) == 'Bearer new-access') {
      return _json(200, {'ok': true});
    }
    return _json(401, {'message': 'Unauthorized'});
  }

  test('401 then refresh then retry succeeds with the new token', () async {
    adapter.handler = meWithRefresh;

    final res = await dio.get<dynamic>('/me');

    expect(res.statusCode, 200);
    expect(session.accessToken, 'new-access');
    expect(session.refreshToken, 'refresh-1');
    expect(adapter.countPath('/auth/refresh'), 1);
    expect(expiredCalls, 0);
  });

  test('retry failing with 500 keeps the session (C4)', () async {
    adapter.handler = (o) {
      if (o.path == '/auth/refresh') {
        return _json(201, {'accessToken': 'new-access', 'user': _user});
      }
      if (_bearer(o) == 'Bearer new-access') {
        return _json(500, {'message': 'boom'});
      }
      return _json(401, {});
    };

    await expectLater(
      dio.get<dynamic>('/me'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          500,
        ),
      ),
    );
    expect(session.accessToken, 'new-access');
    expect(session.clearCalls, 0);
    expect(expiredCalls, 0);
  });

  test('network error during refresh keeps the session (C5)', () async {
    adapter.handler = (o) {
      if (o.path == '/auth/refresh') {
        throw DioException.connectionError(
          requestOptions: o,
          reason: 'offline',
        );
      }
      return _json(401, {});
    };

    try {
      await dio.get<dynamic>('/me');
      fail('should throw');
    } on DioException catch (e) {
      expect(mapDioExceptionToFailure(e), isA<NetworkFailure>());
    }
    expect(session.refreshToken, 'refresh-1');
    expect(session.clearCalls, 0);
    expect(expiredCalls, 0);
  });

  test('server 500 on refresh keeps the session', () async {
    adapter.handler = (o) =>
        o.path == '/auth/refresh' ? _json(503, {}) : _json(401, {});

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect(session.clearCalls, 0);
    expect(expiredCalls, 0);
  });

  test('refresh rejected with 401 clears the session and notifies', () async {
    adapter.handler = (o) => _json(401, {'message': 'Invalid refresh token'});

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect(session.accessToken, isNull);
    expect(session.clearCalls, 1);
    expect(expiredCalls, 1);
  });

  test('401 again after refresh does not loop (A1)', () async {
    adapter.handler = (o) => o.path == '/auth/refresh'
        ? _json(201, {'accessToken': 'new-access', 'user': _user})
        : _json(401, {});

    await expectLater(
      dio.get<dynamic>('/me'),
      throwsA(
        isA<DioException>().having(
          (e) => e.response?.statusCode,
          'status',
          401,
        ),
      ),
    );
    expect(adapter.countPath('/auth/refresh'), 1);
    expect(adapter.countPath('/me'), 2);
    expect(session.clearCalls, 0);
    expect(expiredCalls, 0);
  });

  test('wrong password on login leaves the session alone (A3)', () async {
    adapter.handler = (o) => _json(401, {'message': 'Invalid credentials'});

    await expectLater(
      dio.post<dynamic>('/auth/login', data: {'phone': 'x'}),
      throwsA(isA<DioException>()),
    );
    expect(adapter.countPath('/auth/refresh'), 0);
    expect(session.clearCalls, 0);
    expect(expiredCalls, 0);
  });

  test('visitor without a session: no refresh, no expiry event', () async {
    session
      ..accessToken = null
      ..refreshToken = null;
    adapter.handler = (o) => _json(401, {});

    await expectLater(dio.get<dynamic>('/me'), throwsA(isA<DioException>()));
    expect(adapter.countPath('/auth/refresh'), 0);
    expect(expiredCalls, 0);
  });

  test('multipart upload is resent after refresh (A2)', () async {
    adapter.handler = (o) {
      if (o.path == '/auth/refresh') {
        return _json(201, {'accessToken': 'new-access', 'user': _user});
      }
      if (_bearer(o) == 'Bearer new-access') {
        return _json(201, {'fileId': 12});
      }
      return _json(401, {});
    };
    final form = FormData.fromMap({
      'file': MultipartFile.fromBytes([1, 2, 3], filename: 'a.jpg'),
      'isPublic': 'true',
    });

    final res = await dio.post<dynamic>('/files/upload', data: form);

    expect(res.statusCode, 201);
    expect((res.data as Map)['fileId'], 12);
  });

  test('concurrent 401s share a single refresh', () async {
    adapter.handler = meWithRefresh;

    final results = await Future.wait([
      dio.get<dynamic>('/me'),
      dio.get<dynamic>('/me'),
      dio.get<dynamic>('/me'),
    ]);

    expect(results.every((r) => r.statusCode == 200), isTrue);
    expect(adapter.countPath('/auth/refresh'), 1);
  });

  test(
    'refresh response without user keeps tokens and succeeds (A5)',
    () async {
      adapter.handler = (o) {
        if (o.path == '/auth/refresh') {
          return _json(201, {'accessToken': 'new-access'});
        }
        return _bearer(o) == 'Bearer new-access'
            ? _json(200, {})
            : _json(401, {});
      };

      final res = await dio.get<dynamic>('/me');

      expect(res.statusCode, 200);
      expect(session.accessToken, 'new-access');
      expect(session.userId, '7');
    },
  );

  test('broken secure storage does not hang requests (A4)', () async {
    session.throwOnRead = true;
    adapter.handler = (o) => _json(200, {'ok': true});

    final res = await dio
        .get<dynamic>('/public')
        .timeout(const Duration(seconds: 2));

    expect(res.statusCode, 200);
    expect(_bearer(adapter.calls.single), isNull);
    expect(adapter.calls.single.headers['x-device-id'], 'test-device-id');
  });
}

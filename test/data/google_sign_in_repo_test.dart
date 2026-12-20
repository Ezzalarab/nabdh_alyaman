import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/auth/google_identity.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/network/api_client.dart';
import 'package:nabdh_alyaman/core/network/network_info.dart';
import 'package:nabdh_alyaman/data/datasources/remote/auth_remote_datasource.dart';
import 'package:nabdh_alyaman/data/models/app_config_mapper.dart';
import 'package:nabdh_alyaman/data/repositories/auth_repo_impl.dart';
import 'package:nabdh_alyaman/domain/entities/google_sign_in.dart';

import '../helpers/fake_preferences.dart';
import '../helpers/fake_session.dart';

class _Online implements NetworkInfo {
  @override
  Future<bool> get isConnected async => true;
}

class _Google implements GoogleIdentity {
  String? token = 'id-token';
  int signOuts = 0;

  @override
  Future<String?> idToken() async => token;

  @override
  Future<void> signOut() async => signOuts++;
}

class _Api implements ApiClient {
  Map<String, dynamic> reply = {};
  int status = 200;
  final calls = <(String, Object?)>[];

  @override
  Future<Response<T>> post<T>(
    String path, {
    Object? data,
    Map<String, dynamic>? queryParameters,
    Options? options,
    CancelToken? cancelToken,
  }) async {
    calls.add((path, data));
    final request = RequestOptions(path: path);
    final response = Response<T>(
      requestOptions: request,
      statusCode: status,
      data: reply as T,
    );
    if (status >= 400) {
      throw DioException(
        requestOptions: request,
        response: response,
        type: DioExceptionType.badResponse,
      );
    }
    return response;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

const _tokens = {
  'status': 'AUTHENTICATED',
  'accessToken': 'a',
  'refreshToken': 'r',
  'role': 'DONOR',
  'user': {'id': 5, 'email': 'a@gmail.com'},
};

const _params = GoogleProfileParams(
  registrationToken: 'reg',
  phone: '967771234567',
  fullName: 'Ali Ahmed',
  bloodType: 'O+',
  stateId: 1,
  districtId: 2,
);

void main() {
  late _Api api;
  late _Google google;
  late FakeSession session;
  late AuthRepositoryImpl repo;

  setUp(() {
    api = _Api();
    google = _Google();
    session = FakeSession();
    repo = AuthRepositoryImpl(
      networkInfo: _Online(),
      remote: AuthRemoteDataSourceImpl(api),
      sessionLocal: session,
      prefs: FakePreferences(),
      google: google,
    );
  });

  test('a known account is signed in and saved', () async {
    api.reply = _tokens;

    final out = (await repo.signInWithGoogle()).getOrElse(() => fail('left'));

    expect(out, isA<GoogleSignedIn>());
    expect(api.calls.single.$1, '/auth/google');
    expect(api.calls.single.$2, {'idToken': 'id-token'});
    expect(session.accessToken, 'a');
  });

  test('a new user gets the draft and no session', () async {
    api.reply = {
      'status': 'NEEDS_PROFILE',
      'registrationToken': 'reg',
      'email': 'a@gmail.com',
      'fullName': null,
    };

    final out = (await repo.signInWithGoogle()).getOrElse(() => fail('left'));

    expect(
      out,
      const GoogleNeedsProfile(
        GoogleProfileDraft(registrationToken: 'reg', email: 'a@gmail.com'),
      ),
    );
    expect(session.accessToken, isNull);
  });

  test('closing the picker calls no server', () async {
    google.token = null;

    final out = (await repo.signInWithGoogle()).getOrElse(() => fail('left'));

    expect(out, const GoogleSignInCancelled());
    expect(api.calls, isEmpty);
  });

  test('complete sends the profile and saves the session', () async {
    api.reply = _tokens;

    final res = await repo.completeGoogleProfile(_params);

    expect(res.isRight(), isTrue);
    expect(api.calls.single.$1, '/auth/google/complete');
    expect(api.calls.single.$2, {
      'registrationToken': 'reg',
      'phone': '967771234567',
      'fullName': 'Ali Ahmed',
      'bloodType': 'O+',
      'stateId': 1,
      'districtId': 2,
      'locationId': 2,
    });
    expect(session.refreshToken, 'r');
  });

  test('complete returns the server field errors', () async {
    api
      ..status = 409
      ..reply = {
        'fields': {'phone': 'الرقم مسجّل'},
      };

    final failure = (await repo.completeGoogleProfile(
      _params,
    )).fold((f) => f, (_) => fail('right'));

    expect((failure as FieldErrorsFailure).fields.keys, ['phone']);
  });

  test('logout also signs out of Google', () async {
    await repo.logout();

    expect(google.signOuts, 1);
    expect(session.clearCalls, 1);
  });

  test('the config flag is off unless it says true', () {
    final mapper = AppConfigMapper();
    expect(mapper.toGlobalAppData({}).googleSignInEnabled, isFalse);
    expect(
      mapper.toGlobalAppData({
        'google_signin_enabled': 'false',
      }).googleSignInEnabled,
      isFalse,
    );
    expect(
      mapper.toGlobalAppData({
        'google_signin_enabled': 'true',
      }).googleSignInEnabled,
      isTrue,
    );
  });
}

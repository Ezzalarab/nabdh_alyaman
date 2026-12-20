import 'package:dartz/dartz.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:package_info_plus/package_info_plus.dart';

import '../../core/auth/google_identity.dart';
import '../../core/error/failures.dart';
import '../../core/network/network_info.dart';
import '../../data/datasources/local/preferences_local_datasource.dart';
import '../../data/datasources/local/session_local_datasource.dart';
import '../../data/datasources/remote/auth_remote_datasource.dart';
import '../../data/models/auth_tokens_result.dart';
import '../../domain/entities/auth_session.dart';
import '../../domain/entities/blood_center.dart';
import '../../domain/entities/claim.dart';
import '../../domain/entities/donor_registration_params.dart';
import '../../domain/entities/google_sign_in.dart';
import '../../domain/repositories/auth_repo.dart';

class AuthRepositoryImpl implements AuthRepo {
  AuthRepositoryImpl({
    required NetworkInfo networkInfo,
    required AuthRemoteDataSource remote,
    required SessionLocalDataSource sessionLocal,
    required PreferencesLocalDataSource prefs,
    required GoogleIdentity google,
  }) : _google = google,
       _networkInfo = networkInfo,
       _remote = remote,
       _sessionLocal = sessionLocal,
       _prefs = prefs;

  final NetworkInfo _networkInfo;
  final AuthRemoteDataSource _remote;
  final SessionLocalDataSource _sessionLocal;
  final PreferencesLocalDataSource _prefs;
  final GoogleIdentity _google;

  Future<Either<Failure, T>> _online<T>(Future<T> Function() run) async {
    if (!(await _networkInfo.isConnected)) return Left(OffLineFailure());
    try {
      return Right(await run());
    } catch (e) {
      if (e is Failure) return Left(e);
      if (kDebugMode) {
        print(e);
      }
      return Left(UnknownFailure());
    }
  }

  Future<void> _persistSession(AuthTokensResult r) async {
    await _sessionLocal.saveTokens(
      accessToken: r.accessToken,
      refreshToken: r.refreshToken,
    );
    await _persistSessionMeta(r.session);
  }

  Future<void> _persistSessionMeta(AuthenticatedSession session) async {
    await _sessionLocal.saveUserMeta(
      userId: session.userId,
      role: session.role,
      phone: session.phone,
      email: session.email,
      emailMissing: session.emailMissing,
      emailVerified: session.emailVerified,
    );
  }

  Future<AuthenticatedSession?> _readSessionMeta() async {
    if (!await hasPersistedSession()) return null;
    final id = await _sessionLocal.getUserId();
    final role = await _sessionLocal.getRole();
    if (id == null || id.isEmpty || role == null || role.isEmpty) {
      return null;
    }
    return AuthenticatedSession(
      userId: id,
      role: role,
      phone: await _sessionLocal.getPhone(),
      email: await _sessionLocal.getEmail(),
      emailMissing: await _sessionLocal.getEmailMissing(),
      emailVerified: await _sessionLocal.getEmailVerified(),
    );
  }

  @override
  Future<Either<Failure, AuthenticatedSession>> login({
    required String identifier,
    required String password,
  }) async {
    return _online(() async {
      final result = await _remote.login(
        identifier: identifier,
        password: password,
      );
      await _persistSession(result);
      return result.session;
    });
  }

  @override
  Future<Either<Failure, GoogleSignInOutcome>> signInWithGoogle() =>
      _online(() async {
        final idToken = await _google.idToken();
        if (idToken == null) return const GoogleSignInCancelled();
        switch (await _remote.googleLogin(idToken)) {
          case GoogleAuthTokens(:final tokens):
            await _persistSession(tokens);
            return GoogleSignedIn(tokens.session);
          case GoogleAuthNeedsProfile(:final draft):
            return GoogleNeedsProfile(draft);
        }
      });

  @override
  Future<Either<Failure, AuthenticatedSession>> completeGoogleProfile(
    GoogleProfileParams params,
  ) => _online(() async {
    final result = await _remote.googleComplete(params);
    await _persistSession(result);
    return result.session;
  });

  @override
  Future<Either<Failure, AuthenticatedSession>> registerDonor(
    DonorRegistrationParams params, {
    String? registrationToken,
    bool unverified = false,
  }) async {
    return _online(() async {
      final result = await _remote.registerDonor(
        params,
        registrationToken: registrationToken,
        unverified: unverified,
      );
      await _persistSession(result);
      return result.session;
    });
  }

  @override
  Future<Either<Failure, Unit>> checkRegisterStep(
    String step,
    Map<String, dynamic> fields,
  ) => _online(() async {
    await _remote.checkRegisterStep(step, fields);
    return unit;
  });

  @override
  Future<Either<Failure, bool>> startRegistration({
    required String phone,
    required String email,
    required String password,
  }) => _online(
    () => _remote.startRegistration(
      phone: phone,
      email: email,
      password: password,
    ),
  );

  @override
  Future<Either<Failure, String>> verifyRegistration({
    required String phone,
    required String email,
    required String code,
  }) => _online(
    () => _remote.verifyRegistration(phone: phone, email: email, code: code),
  );

  @override
  Future<Either<Failure, Unit>> logout() async {
    final refresh = await _sessionLocal.getRefreshToken();
    String deviceToken = '';
    try {
      deviceToken = await FirebaseMessaging.instance.getToken() ?? '';
    } catch (_) {}
    if (refresh != null &&
        refresh.isNotEmpty &&
        await _networkInfo.isConnected) {
      try {
        await _remote.logout(refreshToken: refresh, deviceToken: deviceToken);
      } catch (_) {
        // Best-effort: still clear locally.
      }
    }
    await _sessionLocal.clearSession();
    await _google.signOut();
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> deleteAccount() async {
    final res = await _online(() async {
      await _remote.deleteAccount();
      return unit;
    });
    if (res.isRight()) {
      // الخادم حذف الجلسات ورموز الإشعارات؛ يبقى مسح الجلسة من الجهاز.
      await _sessionLocal.clearSession();
      await _google.signOut();
    }
    return res;
  }

  @override
  Future<Either<Failure, Unit>> forgotPassword({
    required String identifier,
  }) async {
    return _online(() async {
      await _remote.forgotPassword(identifier: identifier);
      return unit;
    });
  }

  @override
  Future<Either<Failure, String>> verifyOtpForReset({
    required String identifier,
    required String code,
  }) async {
    return _online(() async {
      return await _remote.verifyOtp(identifier: identifier, code: code);
    });
  }

  @override
  Future<Either<Failure, Unit>> resetPasswordWithToken({
    required String resetToken,
    required String newPassword,
  }) async {
    return _online(() async {
      await _remote.resetPassword(
        resetToken: resetToken,
        newPassword: newPassword,
      );
      return unit;
    });
  }

  @override
  Future<Either<Failure, AuthenticatedSession>> completeProfileEmail({
    required String email,
  }) async {
    return _online(() async {
      await _remote.completeProfileEmail(email: email);
      final current = await _readSessionMeta();
      if (current == null) throw WrongDataFailure();
      final updated = current.copyWith(
        email: email.trim(),
        emailMissing: false,
      );
      await _persistSessionMeta(updated);
      return updated;
    });
  }

  @override
  Future<Either<Failure, Unit>> sendEmailVerification() async {
    return _online(() async {
      await _remote.sendEmailVerification();
      return unit;
    });
  }

  @override
  Future<Either<Failure, Unit>> requestPhoneChange(String phone) {
    return _online(() async {
      await _remote.requestPhoneChange(phone);
      return unit;
    });
  }

  @override
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  }) {
    return _online(() => _remote.confirmPhoneChange(phone: phone, code: code));
  }

  @override
  Future<Either<Failure, AuthenticatedSession>> verifyEmail({
    required String code,
  }) async {
    return _online(() async {
      await _remote.verifyEmail(code: code);
      final current = await _readSessionMeta();
      if (current == null) throw WrongDataFailure();
      final updated = current.copyWith(emailVerified: true);
      await _persistSessionMeta(updated);
      return updated;
    });
  }

  @override
  Future<Either<Failure, IdentifyResult>> identify({
    required String identifier,
  }) => _online(() => _remote.identify(identifier: identifier));

  @override
  Future<Either<Failure, ClaimLookup>> claimStart({
    required String identifier,
  }) => _online(() => _remote.claimStart(identifier: identifier));

  @override
  Future<Either<Failure, ClaimVerified>> claimVerify({
    required String identifier,
    required String code,
  }) => _online(() => _remote.claimVerify(identifier: identifier, code: code));

  @override
  Future<Either<Failure, ClaimLookup>> claimLookup({
    required String identifier,
  }) async {
    return _online(() => _remote.claimLookup(identifier: identifier));
  }

  @override
  Future<Either<Failure, Unit>> claimEmailCode({
    required String identifier,
    required String email,
  }) => _online(() async {
    await _remote.claimEmailCode(identifier: identifier, email: email);
    return unit;
  });

  @override
  Future<Either<Failure, Unit>> claimSendCode({
    required String identifier,
  }) async {
    return _online(() async {
      await _remote.claimSendCode(identifier: identifier);
      return unit;
    });
  }

  @override
  Future<Either<Failure, AuthenticatedSession>> claimComplete(
    ClaimCompleteParams params,
  ) async {
    return _online(() async {
      final result = await _remote.claimComplete(params);
      await _persistSession(result);
      return result.session;
    });
  }

  static const _areaKey = 'guest_location_id';
  static const _sentKey = 'guest_device_sent';

  Future<({String token, String platform})?> _pushIdentity() async {
    final token = await FirebaseMessaging.instance.getToken();
    if (token == null || token.isEmpty) return null;
    final platform = switch (defaultTargetPlatform) {
      TargetPlatform.iOS => 'ios',
      TargetPlatform.android => 'android',
      TargetPlatform.linux ||
      TargetPlatform.macOS ||
      TargetPlatform.windows ||
      TargetPlatform.fuchsia => kIsWeb ? 'web' : 'android',
    };
    return (token: token, platform: platform);
  }

  Future<String?> _appVersion() async {
    try {
      final v = (await PackageInfo.fromPlatform()).version;
      return v.length > 32 ? v.substring(0, 32) : v;
    } catch (_) {
      return null;
    }
  }

  Future<int?> _chosenArea() async =>
      int.tryParse(await _prefs.getString(_areaKey) ?? '');

  @override
  Future<Either<Failure, Unit>> registerDeviceIfPossible() async {
    if (!(await _networkInfo.isConnected)) return const Right(unit);
    try {
      final id = await _pushIdentity();
      if (id == null) return const Right(unit);
      await _remote.registerDevice(
        token: id.token,
        platform: id.platform,
        appVersion: await _appVersion(),
        locale: 'ar',
        locationId: await _chosenArea(),
      );
    } catch (_) {}
    return const Right(unit);
  }

  @override
  Future<Either<Failure, Unit>> registerGuestDeviceIfPossible() async {
    try {
      // A signed-in user is registered with the account.
      if (await hasPersistedSession()) return const Right(unit);
      if (!(await _networkInfo.isConnected)) return const Right(unit);
      final id = await _pushIdentity();
      if (id == null) return const Right(unit);
      final version = await _appVersion();
      final area = await _chosenArea();
      final fingerprint = '${id.token}|$version|$area';
      if (await _prefs.getString(_sentKey) == fingerprint) {
        return const Right(unit);
      }
      await _remote.registerGuestDevice(
        token: id.token,
        platform: id.platform,
        appVersion: version,
        locale: 'ar',
        locationId: area,
      );
      // Remembered even on failure: the app retries at its next start, and
      // the server limits repeats per device.
      await _prefs.setString(_sentKey, fingerprint);
    } catch (_) {}
    return const Right(unit);
  }

  @override
  Future<void> guestAreaChosen(int locationId) async {
    try {
      if (await _chosenArea() == locationId) return;
      await _prefs.setString(_areaKey, '$locationId');
      await registerGuestDeviceIfPossible();
    } catch (_) {}
  }

  @override
  Future<bool> hasPersistedSession() async {
    final a = await _sessionLocal.getAccessToken();
    final r = await _sessionLocal.getRefreshToken();
    return a != null && a.isNotEmpty && r != null && r.isNotEmpty;
  }

  @override
  Future<AuthenticatedSession?> readPersistedSessionMeta() async {
    return _readSessionMeta();
  }

  @override
  Future<Either<Failure, Unit>> signUpCenter({
    required BloodCenter center,
  }) async {
    return Left(
      ValidationFailure(
        message:
            'إنشاء حساب المركز يتم من الإدارة فقط. تواصل مع فريق نبض اليمن للحصول على بيانات الدخول.',
      ),
    );
  }
}

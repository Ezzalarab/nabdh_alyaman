import 'package:dio/dio.dart';

import '../../../core/auth/auth_response_parser.dart';
import '../../../core/error/failures.dart';
import '../../../core/network/api_client.dart';
import '../../../core/network/api_endpoints.dart';
import '../../../core/network/api_exception_mapper.dart';
import '../../../domain/entities/donor_registration_params.dart';
import '../../../domain/entities/google_sign_in.dart';
import '../../../domain/entities/claim.dart';
import '../../models/auth_tokens_result.dart';
import '../../models/claim_lookup_mapper.dart';

/// Answer of `POST auth/google`.
sealed class GoogleAuthResponse {}

class GoogleAuthTokens extends GoogleAuthResponse {
  GoogleAuthTokens(this.tokens);
  final AuthTokensResult tokens;
}

class GoogleAuthNeedsProfile extends GoogleAuthResponse {
  GoogleAuthNeedsProfile(this.draft);
  final GoogleProfileDraft draft;
}

abstract class AuthRemoteDataSource {
  Future<AuthTokensResult> login({
    required String identifier,
    required String password,
  });

  Future<AuthTokensResult> registerDonor(
    DonorRegistrationParams p, {
    String? registrationToken,
    bool unverified = false,
  });

  /// `POST auth/google` — the session, or what a new user still has to fill.
  Future<GoogleAuthResponse> googleLogin(String idToken);

  /// `POST auth/google/complete` — creates the account.
  Future<AuthTokensResult> googleComplete(GoogleProfileParams params);

  /// `POST auth/register/check` — validates one step without saving.
  /// Returns false when the server predates the endpoint (404).
  Future<bool> checkRegisterStep(String step, Map<String, dynamic> fields);

  /// `POST auth/register/start` — emails a code. False on an older server.
  Future<bool> startRegistration({
    required String phone,
    required String email,
    required String password,
  });

  /// `POST auth/register/verify` — returns the registration token.
  Future<String> verifyRegistration({
    required String phone,
    required String email,
    required String code,
  });

  Future<void> logout({
    required String refreshToken,
    required String deviceToken,
  });

  Future<void> registerDevice({
    required String token,
    required String platform,
    String? appVersion,
    String? locale,
    int? locationId,
  });

  /// POST /auth/device/guest: no sign-in; the server limits it per device.
  /// Fails silently.
  Future<void> registerGuestDevice({
    required String token,
    required String platform,
    String? appVersion,
    String? locale,
    int? locationId,
  });

  /// DELETE /auth/account — حذف الحساب نهائيًا من الخادم.
  Future<void> deleteAccount();

  Future<void> forgotPassword({required String identifier});

  Future<String> verifyOtp({required String identifier, required String code});

  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  });

  Future<void> completeProfileEmail({required String email});

  Future<void> sendEmailVerification();

  Future<void> verifyEmail({required String code});
  Future<void> requestPhoneChange(String phone);
  Future<String> confirmPhoneChange({
    required String phone,
    required String code,
  });

  /// `POST auth/claim/identify` — login | claim | register.
  Future<IdentifyResult> identify({required String identifier});

  /// `POST auth/claim/start` — يرسل الرمز ويعيد القناع بلا بيانات شخصية.
  Future<ClaimLookup> claimStart({required String identifier});

  /// `POST auth/claim/verify` — يتحقق من الرمز ويعيد التوكن والبيانات.
  Future<ClaimVerified> claimVerify({
    required String identifier,
    required String code,
  });

  /// `POST auth/claim/lookup` (قديم) — يُرسل الرمز تلقائيًا إن لزم.
  Future<ClaimLookup> claimLookup({required String identifier});

  /// `POST auth/claim/send-code` — إعادة إرسال الرمز.
  Future<void> claimSendCode({required String identifier});

  /// `POST auth/claim/email-code` — code to the new email of a record
  /// that has none.
  Future<void> claimEmailCode({
    required String identifier,
    required String email,
  });

  /// `POST auth/claim/complete` — يعيد الجلسة كالتسجيل.
  Future<AuthTokensResult> claimComplete(ClaimCompleteParams params);
}

class AuthRemoteDataSourceImpl implements AuthRemoteDataSource {
  AuthRemoteDataSourceImpl(this._api);

  final ApiClient _api;

  int _normStatus(Response<dynamic>? r) => r?.statusCode ?? 0;

  @override
  Future<AuthTokensResult> login({
    required String identifier,
    required String password,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authLogin,
        data: {'identifier': identifier, 'password': password},
      );
      final s = _normStatus(res);
      final data = res.data;
      if (s != 201 && s != 200 || data == null) {
        throw WrongDataFailure();
      }
      return parseAuthTokensResult(data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<GoogleAuthResponse> googleLogin(String idToken) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authGoogle,
        data: {'idToken': idToken},
      );
      final data = res.data;
      if (data == null) throw WrongDataFailure();
      if (data['status'] == 'NEEDS_PROFILE') {
        final token = data['registrationToken']?.toString() ?? '';
        final email = data['email']?.toString() ?? '';
        if (token.isEmpty || email.isEmpty) throw WrongDataFailure();
        return GoogleAuthNeedsProfile(
          GoogleProfileDraft(
            registrationToken: token,
            email: email,
            fullName: data['fullName']?.toString(),
          ),
        );
      }
      return GoogleAuthTokens(parseAuthTokensResult(data));
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<AuthTokensResult> googleComplete(GoogleProfileParams params) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authGoogleComplete,
        data: params.toJson(),
      );
      final data = res.data;
      if (data == null) throw WrongDataFailure();
      return parseAuthTokensResult(data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<bool> checkRegisterStep(
    String step,
    Map<String, dynamic> fields,
  ) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authRegisterCheck,
        data: {'step': step, ...fields},
      );
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return false;
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<bool> startRegistration({
    required String phone,
    required String email,
    required String password,
  }) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authRegisterStart,
        data: {'phone': phone, 'email': email, 'password': password},
      );
      return true;
    } on DioException catch (e) {
      if (e.response?.statusCode == 404) return false;
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<String> verifyRegistration({
    required String phone,
    required String email,
    required String code,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authRegisterVerify,
        data: {'phone': phone, 'email': email, 'code': code.trim()},
      );
      final token = res.data?['registrationToken']?.toString() ?? '';
      if (token.isEmpty) throw WrongDataFailure();
      return token;
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<AuthTokensResult> registerDonor(
    DonorRegistrationParams p, {
    String? registrationToken,
    bool unverified = false,
  }) async {
    final body = <String, dynamic>{
      'fullName': p.fullName,
      'phone': p.phone,
      'email': p.email.trim(),
      'password': p.password,
      'bloodType': p.bloodType,
      'stateId': p.stateId,
      'districtId': p.districtId,
      'locationId': p.locationId,
    };
    if (p.gender != null && p.gender!.isNotEmpty) body['gender'] = p.gender;
    if (p.areaText.isNotEmpty) body['areaText'] = p.areaText;
    if (p.lat != null) body['lat'] = p.lat;
    if (p.lon != null) body['lon'] = p.lon;
    if (registrationToken != null) {
      body['registrationToken'] = registrationToken;
      body.remove('phone');
      body.remove('email');
    }

    try {
      final res = await _api.post<Map<String, dynamic>>(
        registrationToken != null
            ? ApiEndpoints.authRegisterComplete
            : unverified
            ? ApiEndpoints.authRegisterPending
            : ApiEndpoints.authRegister,
        data: body,
      );
      final s = _normStatus(res);
      final data = res.data;
      if (s != 201 && s != 200 || data == null) {
        throw WrongDataFailure();
      }
      return parseAuthTokensResult(data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> deleteAccount() async {
    try {
      await _api.delete<Map<String, dynamic>>(ApiEndpoints.authAccount);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> logout({
    required String refreshToken,
    required String deviceToken,
  }) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authLogout,
        data: {'refreshToken': refreshToken, 'deviceToken': deviceToken},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> registerDevice({
    required String token,
    required String platform,
    String? appVersion,
    String? locale,
    int? locationId,
  }) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authDevice,
        data: _deviceBody(token, platform, appVersion, locale, locationId),
      );
    } on DioException catch (_) {
      // Ignore device registration failures (non-blocking UX).
    }
  }

  @override
  Future<void> registerGuestDevice({
    required String token,
    required String platform,
    String? appVersion,
    String? locale,
    int? locationId,
  }) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authDeviceGuest,
        data: _deviceBody(token, platform, appVersion, locale, locationId),
      );
    } on DioException catch (_) {
      // A guest's registration never disturbs the app.
    }
  }

  Map<String, Object> _deviceBody(
    String token,
    String platform,
    String? appVersion,
    String? locale,
    int? locationId,
  ) => {
    'token': token,
    'platform': platform,
    'appVersion': ?appVersion,
    'locale': ?locale,
    'locationId': ?locationId,
  };

  @override
  Future<void> forgotPassword({required String identifier}) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authForgotPassword,
        data: {'identifier': identifier},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<String> verifyOtp({
    required String identifier,
    required String code,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authVerifyOtp,
        data: {'identifier': identifier, 'code': code},
      );
      final data = res.data;
      final rt = data?['resetToken'] as String?;
      if (rt == null || rt.isEmpty) throw WrongDataFailure();
      return rt;
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> resetPassword({
    required String resetToken,
    required String newPassword,
  }) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authResetPassword,
        data: {'resetToken': resetToken, 'newPassword': newPassword},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> completeProfileEmail({required String email}) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authProfileEmail,
        data: {'email': email.trim()},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> sendEmailVerification() async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authEmailSendVerification,
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> requestPhoneChange(String phone) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authPhoneChangeRequest,
        data: {'phone': phone},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<String> confirmPhoneChange({
    required String phone,
    required String code,
  }) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authPhoneChangeConfirm,
        data: {'phone': phone, 'code': code.trim()},
      );
      return res.data?['phone']?.toString() ?? phone;
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> verifyEmail({required String code}) async {
    try {
      await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authEmailVerify,
        data: {'code': code.trim()},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<IdentifyResult> identify({required String identifier}) async {
    try {
      final res = await _api.post<dynamic>(
        ApiEndpoints.authIdentify,
        data: {'identifier': identifier},
      );
      return identifyResultFromJson(res.data) ?? (throw WrongDataFailure());
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<ClaimLookup> claimStart({required String identifier}) async {
    try {
      final res = await _api.post<dynamic>(
        ApiEndpoints.authClaimStart,
        data: {'identifier': identifier},
      );
      return claimStartFromJson(res.data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<ClaimVerified> claimVerify({
    required String identifier,
    required String code,
  }) async {
    try {
      final res = await _api.post<dynamic>(
        ApiEndpoints.authClaimVerify,
        data: {'identifier': identifier, 'code': code},
      );
      return claimVerifiedFromJson(res.data) ?? (throw WrongDataFailure());
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<ClaimLookup> claimLookup({required String identifier}) async {
    try {
      final res = await _api.post<dynamic>(
        ApiEndpoints.authClaimLookup,
        data: {'identifier': identifier},
      );
      return claimLookupFromJson(res.data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> claimSendCode({required String identifier}) async {
    try {
      await _api.post<dynamic>(
        ApiEndpoints.authClaimSendCode,
        data: {'identifier': identifier},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<void> claimEmailCode({
    required String identifier,
    required String email,
  }) async {
    try {
      await _api.post<dynamic>(
        ApiEndpoints.authClaimEmailCode,
        data: {'identifier': identifier, 'email': email},
      );
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }

  @override
  Future<AuthTokensResult> claimComplete(ClaimCompleteParams params) async {
    try {
      final res = await _api.post<Map<String, dynamic>>(
        ApiEndpoints.authClaimComplete,
        data: params.toJson(),
      );
      final s = _normStatus(res);
      final data = res.data;
      if (s != 201 && s != 200 || data == null) {
        throw WrongDataFailure();
      }
      return parseAuthTokensResult(data);
    } on DioException catch (e) {
      throw mapDioExceptionToFailure(e);
    }
  }
}

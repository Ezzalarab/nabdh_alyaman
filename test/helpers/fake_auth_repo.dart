import 'package:dartz/dartz.dart';

import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/entities/auth_session.dart';
import 'package:nabdh_alyaman/domain/entities/blood_center.dart';
import 'package:nabdh_alyaman/domain/entities/claim.dart';
import 'package:nabdh_alyaman/domain/entities/donor_registration_params.dart';
import 'package:nabdh_alyaman/domain/entities/google_sign_in.dart';
import 'package:nabdh_alyaman/domain/repositories/auth_repo.dart';

class FakeAuthRepo implements AuthRepo {
  @override
  Future<Either<Failure, Unit>> requestPhoneChange(String phone) async =>
      const Right(unit);

  @override
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  }) async => Right(phone);

  AuthenticatedSession? persistedSession;
  Either<Failure, AuthenticatedSession>? loginResult;
  Either<Failure, AuthenticatedSession>? registerResult;
  Either<Failure, AuthenticatedSession>? completeEmailResult;
  Either<Failure, Unit>? sendVerificationResult;
  Either<Failure, AuthenticatedSession>? verifyEmailResult;

  @override
  Future<Either<Failure, AuthenticatedSession>> login({
    required String identifier,
    required String password,
  }) async {
    return loginResult ??
        const Right(AuthenticatedSession(userId: '1', role: 'DONOR'));
  }

  @override
  Future<Either<Failure, Unit>> checkRegisterStep(
    String step,
    Map<String, dynamic> fields,
  ) async => const Right(unit);

  @override
  Future<Either<Failure, bool>> startRegistration({
    required String phone,
    required String email,
    required String password,
  }) async => const Right(false);

  @override
  Future<Either<Failure, String>> verifyRegistration({
    required String phone,
    required String email,
    required String code,
  }) async => const Right('token');

  @override
  Future<Either<Failure, AuthenticatedSession>> registerDonor(
    DonorRegistrationParams params, {
    String? registrationToken,
    bool unverified = false,
  }) async {
    registerCalls.add(params);
    return registerResult ??
        const Right(AuthenticatedSession(userId: '2', role: 'DONOR'));
  }

  final registerCalls = <DonorRegistrationParams>[];
  Either<Failure, GoogleSignInOutcome>? googleResult;
  Either<Failure, AuthenticatedSession>? googleCompleteResult;
  final googleCompleteCalls = <GoogleProfileParams>[];

  @override
  Future<Either<Failure, GoogleSignInOutcome>> signInWithGoogle() async =>
      googleResult ?? const Right(GoogleSignInCancelled());

  @override
  Future<Either<Failure, AuthenticatedSession>> completeGoogleProfile(
    GoogleProfileParams params,
  ) async {
    googleCompleteCalls.add(params);
    return googleCompleteResult ??
        const Right(AuthenticatedSession(userId: '7', role: 'DONOR'));
  }

  @override
  Future<Either<Failure, Unit>> logout() async => const Right(unit);

  Either<Failure, Unit>? deleteAccountResult;

  @override
  Future<Either<Failure, Unit>> deleteAccount() async =>
      deleteAccountResult ?? const Right(unit);

  @override
  Future<Either<Failure, Unit>> forgotPassword({
    required String identifier,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, String>> verifyOtpForReset({
    required String identifier,
    required String code,
  }) async => const Right('reset-token');

  @override
  Future<Either<Failure, Unit>> resetPasswordWithToken({
    required String resetToken,
    required String newPassword,
  }) async => const Right(unit);

  @override
  Future<Either<Failure, AuthenticatedSession>> completeProfileEmail({
    required String email,
  }) async {
    return completeEmailResult ??
        Right(
          AuthenticatedSession(
            userId: '1',
            role: 'DONOR',
            email: email,
            emailMissing: false,
          ),
        );
  }

  @override
  Future<Either<Failure, Unit>> sendEmailVerification() async {
    return sendVerificationResult ?? const Right(unit);
  }

  @override
  Future<Either<Failure, AuthenticatedSession>> verifyEmail({
    required String code,
  }) async {
    return verifyEmailResult ??
        const Right(
          AuthenticatedSession(userId: '1', role: 'DONOR', emailVerified: true),
        );
  }

  Either<Failure, IdentifyResult>? identifyResult;
  Either<Failure, ClaimLookup>? claimStartResult;
  Either<Failure, ClaimVerified>? claimVerifyResult;
  final identifyCalls = <String>[];
  final claimStartCalls = <String>[];
  final claimVerifyCalls = <(String, String)>[];

  @override
  Future<Either<Failure, IdentifyResult>> identify({
    required String identifier,
  }) async {
    identifyCalls.add(identifier);
    return identifyResult ??
        const Right(IdentifyResult(next: IdentifyNext.login));
  }

  @override
  Future<Either<Failure, ClaimLookup>> claimStart({
    required String identifier,
  }) async {
    claimStartCalls.add(identifier);
    // الافتراضي: خادم قديم بلا claim/start، فيسقط المسار إلى lookup.
    return claimStartResult ?? Left(NotFoundFailure());
  }

  @override
  Future<Either<Failure, ClaimVerified>> claimVerify({
    required String identifier,
    required String code,
  }) async {
    claimVerifyCalls.add((identifier, code));
    return claimVerifyResult ?? Left(WrongDataFailure());
  }

  Either<Failure, ClaimLookup>? claimLookupResult;
  @override
  Future<Either<Failure, Unit>> claimEmailCode({
    required String identifier,
    required String email,
  }) async => const Right(unit);

  Either<Failure, Unit>? claimSendCodeResult;
  Either<Failure, AuthenticatedSession>? claimCompleteResult;
  final claimLookupCalls = <String>[];
  final claimSendCodeCalls = <String>[];
  final claimCompleteCalls = <ClaimCompleteParams>[];

  @override
  Future<Either<Failure, ClaimLookup>> claimLookup({
    required String identifier,
  }) async {
    claimLookupCalls.add(identifier);
    return claimLookupResult ?? const Right(ClaimLookup.notClaimable());
  }

  @override
  Future<Either<Failure, Unit>> claimSendCode({
    required String identifier,
  }) async {
    claimSendCodeCalls.add(identifier);
    return claimSendCodeResult ?? const Right(unit);
  }

  @override
  Future<Either<Failure, AuthenticatedSession>> claimComplete(
    ClaimCompleteParams params,
  ) async {
    claimCompleteCalls.add(params);
    return claimCompleteResult ??
        const Right(AuthenticatedSession(userId: '9', role: 'DONOR'));
  }

  @override
  Future<Either<Failure, Unit>> registerDeviceIfPossible() async =>
      const Right(unit);

  @override
  Future<Either<Failure, Unit>> registerGuestDeviceIfPossible() async =>
      const Right(unit);

  @override
  Future<void> guestAreaChosen(int locationId) async {}

  @override
  Future<bool> hasPersistedSession() async => persistedSession != null;

  @override
  Future<AuthenticatedSession?> readPersistedSessionMeta() async =>
      persistedSession;

  @override
  Future<Either<Failure, Unit>> signUpCenter({
    required BloodCenter center,
  }) async => Left(ValidationFailure(message: 'disabled'));
}

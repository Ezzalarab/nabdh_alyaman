import 'package:dartz/dartz.dart';

import '../../core/error/failures.dart';
import '../entities/auth_session.dart';
import '../entities/claim.dart';
import '../entities/donor_registration_params.dart';
import '../entities/google_sign_in.dart';
import '../entities/blood_center.dart';

abstract class AuthRepo {
  Future<Either<Failure, AuthenticatedSession>> login({
    required String identifier,
    required String password,
  });

  /// Google account picker, then the server. `Right(GoogleSignInCancelled)`
  /// when the user closes the picker.
  Future<Either<Failure, GoogleSignInOutcome>> signInWithGoogle();

  /// Creates the account of a new Google user and saves the session.
  Future<Either<Failure, AuthenticatedSession>> completeGoogleProfile(
    GoogleProfileParams params,
  );

  /// [unverified] saves the account now; its email is confirmed later.
  Future<Either<Failure, AuthenticatedSession>> registerDonor(
    DonorRegistrationParams params, {
    String? registrationToken,
    bool unverified = false,
  });

  /// Validates one sign-up step on the server (nothing is saved). An older
  /// server without the endpoint counts as valid.
  Future<Either<Failure, Unit>> checkRegisterStep(
    String step,
    Map<String, dynamic> fields,
  );

  /// Emails a verification code. `Right(false)`: the server has no
  /// verification step, register directly.
  Future<Either<Failure, bool>> startRegistration({
    required String phone,
    required String email,
    required String password,
  });

  Future<Either<Failure, String>> verifyRegistration({
    required String phone,
    required String email,
    required String code,
  });

  Future<Either<Failure, Unit>> logout();

  /// Permanently deletes the account on the server, then clears the local session.
  Future<Either<Failure, Unit>> deleteAccount();

  Future<Either<Failure, Unit>> forgotPassword({required String identifier});

  Future<Either<Failure, String>> verifyOtpForReset({
    required String identifier,
    required String code,
  });

  Future<Either<Failure, Unit>> resetPasswordWithToken({
    required String resetToken,
    required String newPassword,
  });

  Future<Either<Failure, AuthenticatedSession>> completeProfileEmail({
    required String email,
  });

  Future<Either<Failure, Unit>> sendEmailVerification();

  /// Sends a code to the account's verified email to confirm a new phone.
  Future<Either<Failure, Unit>> requestPhoneChange(String phone);

  /// Confirms the code; returns the phone as the server stored it.
  Future<Either<Failure, String>> confirmPhoneChange({
    required String phone,
    required String code,
  });

  Future<Either<Failure, AuthenticatedSession>> verifyEmail({
    required String code,
  });

  /// الخطوة التالية من الهاتف/البريد: دخول أو مطالبة أو تسجيل جديد.
  Future<Either<Failure, IdentifyResult>> identify({
    required String identifier,
  });

  /// يرسل رمز المطالبة ويعيد القناع فقط (بلا prefill).
  Future<Either<Failure, ClaimLookup>> claimStart({required String identifier});

  /// يتحقق من الرمز ويعيد توكن المطالبة وبيانات السجل.
  Future<Either<Failure, ClaimVerified>> claimVerify({
    required String identifier,
    required String code,
  });

  /// (للخوادم القديمة) يبحث عن سجل متبرع قابل للمطالبة؛ `claimable:false` ليس خطأ.
  Future<Either<Failure, ClaimLookup>> claimLookup({
    required String identifier,
  });

  Future<Either<Failure, Unit>> claimSendCode({required String identifier});

  Future<Either<Failure, Unit>> claimEmailCode({
    required String identifier,
    required String email,
  });

  /// يكمل المطالبة ويحفظ الجلسة (الدخول مباشرة).
  Future<Either<Failure, AuthenticatedSession>> claimComplete(
    ClaimCompleteParams params,
  );

  Future<Either<Failure, Unit>> registerDeviceIfPossible();

  /// A guest's push token, so it is on record before any sign-in. Sent on the
  /// first run and when the token, the app version or the chosen area change;
  /// never twice with the same values. Errors are ignored.
  Future<Either<Failure, Unit>> registerGuestDeviceIfPossible();

  /// Remembers the area a guest chose (a governorate or district id) and
  /// reports it when it differs from the last one sent.
  Future<void> guestAreaChosen(int locationId);

  Future<bool> hasPersistedSession();

  /// When tokens exist, restores [AuthenticatedSession] from secure meta (no API call).
  Future<AuthenticatedSession?> readPersistedSessionMeta();

  Future<Either<Failure, Unit>> signUpCenter({required BloodCenter center});
}

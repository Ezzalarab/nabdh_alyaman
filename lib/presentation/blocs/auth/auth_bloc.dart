import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../core/auth/auth_identifier.dart';
import '../../../core/error/failures.dart';
import '../../../core/session/session_lifecycle.dart';
import '../../../data/datasources/local/preferences_local_datasource.dart';
import '../../../domain/entities/auth_session.dart';
import '../../../domain/entities/google_sign_in.dart';
import '../../../domain/repositories/auth_repo.dart';
import 'auth_event.dart';
import 'auth_state.dart';

/// Global session Bloc (lazySingleton in GetIt).
class AuthBloc extends Bloc<AuthEvent, AuthState> {
  AuthBloc({
    required AuthRepo authRepo,
    required SessionLifecycle sessionLifecycle,
    required PreferencesLocalDataSource preferences,
  }) : _authRepo = authRepo,
       _sessionLifecycle = sessionLifecycle,
       _preferences = preferences,
       super(AuthInitial()) {
    on<AuthCheckRequested>(_onCheck);
    on<AuthLoginSubmitted>(_onLogin);
    on<AuthRegisterDonorSubmitted>(_onRegister);
    on<GoogleSignInRequested>(_onGoogle);
    on<AuthLogoutRequested>(_onLogout);
    on<AuthDeleteAccountRequested>(_onDeleteAccount);
    on<AuthForgotPasswordSubmitted>(_onForgot);
    on<AuthOtpVerified>(_onOtp);
    on<AuthPasswordResetSubmitted>(_onReset);
    on<AuthCompleteEmailSubmitted>(_onCompleteEmail);
    on<AuthCompleteEmailSkipped>(_onCompleteEmailSkipped);
    on<AuthSendEmailVerificationRequested>(_onSendEmailVerification);
    on<AuthVerifyEmailSubmitted>(_onVerifyEmail);
    on<AuthSessionExpired>(_onSessionExpired);
    on<AuthClaimCompleted>((e, emit) => _emitAfterAuth(emit, e.session));

    _expiredListener = () => add(AuthSessionExpired());
    _sessionLifecycle.addSessionExpiredListener(_expiredListener);
  }

  final AuthRepo _authRepo;
  final SessionLifecycle _sessionLifecycle;
  final PreferencesLocalDataSource _preferences;
  late final void Function() _expiredListener;

  Future<void> _emitAfterAuth(
    Emitter<AuthState> emit,
    AuthenticatedSession session,
  ) async {
    // Push-token registration must never delay sign-in or the splash screen.
    unawaited(_authRepo.registerDeviceIfPossible());
    if (session.emailMissing &&
        !await _preferences.isEmailCompletionPromptDismissed(session.userId)) {
      emit(AuthNeedsEmailCompletion(session));
      return;
    }
    emit(AuthAuthenticated(session));
  }

  Future<void> _onCheck(
    AuthCheckRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final session = await _authRepo.readPersistedSessionMeta();
    if (session == null) {
      emit(AuthUnauthenticated());
      return;
    }
    await _emitAfterAuth(emit, session);
  }

  Future<void> _onLogin(
    AuthLoginSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final id = normalizeAuthIdentifier(event.identifier);
    if (id == null || id.isEmpty) {
      emit(AuthFailure('تأكد من صحة رقم الهاتف أو البريد الإلكتروني'));
      emit(AuthUnauthenticated());
      return;
    }
    final res = await _authRepo.login(identifier: id, password: event.password);
    await res.fold((failure) async {
      if (failure is ForbiddenFailure && failure.isAccountClaimable) {
        emit(
          AuthClaimRequired(
            identifier: id,
            message: arabicServerMessage(failure.message),
            claim: failure.claim,
          ),
        );
        emit(AuthUnauthenticated());
        return;
      }
      if (failure is ForbiddenFailure &&
          failure.apiCode == 'NEEDS_FIREBASE_PASSWORD') {
        emit(
          AuthFailure(
            failure.message ??
                'يُرجى تعيين كلمة مرور جديدة عبر «نسيت كلمة المرور»',
            needsForgotPasswordRedirect: true,
          ),
        );
        emit(AuthUnauthenticated());
        return;
      }
      if (failure is ForbiddenFailure && failure.apiCode == 'BLOCKED') {
        emit(
          AuthFailure(
            failure.message ?? 'تم حظر حسابك. يُرجى التواصل مع الدعم.',
          ),
        );
        emit(AuthUnauthenticated());
        return;
      }
      if (failure is UnauthorizedFailure &&
          failure.apiCode == 'USE_GOOGLE_SIGNIN') {
        emit(AuthFailure(useGoogleSignInMessage));
        emit(AuthUnauthenticated());
        return;
      }
      emit(AuthFailure(_mapFailureMessage(failure)));
      emit(AuthUnauthenticated());
    }, (session) async => _emitAfterAuth(emit, session));
  }

  Future<void> _onGoogle(
    GoogleSignInRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final res = await _authRepo.signInWithGoogle();
    await res.fold(
      (failure) async {
        // The record exists but its owner never set a password.
        final claimable =
            failure is ForbiddenFailure && failure.isAccountClaimable;
        emit(
          AuthFailure(
            failure is UnauthorizedFailure
                ? _arabicOr(
                    failure.message,
                    'تعذّر الدخول بجوجل، حاول مرة أخرى',
                  )
                : _mapFailureMessage(failure),
            needsForgotPasswordRedirect: claimable,
          ),
        );
        emit(AuthUnauthenticated());
      },
      (outcome) async {
        switch (outcome) {
          case GoogleSignedIn(:final session):
            await _emitAfterAuth(emit, session);
          case GoogleNeedsProfile(:final draft):
            emit(AuthNeedsGoogleProfile(draft));
            emit(AuthUnauthenticated());
          case GoogleSignInCancelled():
            emit(AuthUnauthenticated());
        }
      },
    );
  }

  Future<void> _onRegister(
    AuthRegisterDonorSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final res = await _authRepo.registerDonor(
      event.params,
      registrationToken: event.registrationToken,
    );
    await res.fold((failure) async {
      if (failure is ConflictFailure && failure.isAccountClaimable) {
        emit(
          AuthClaimRequired(
            identifier: event.params.phone,
            message: arabicServerMessage(failure.message),
            claim: failure.claim,
          ),
        );
        emit(AuthUnauthenticated());
        return;
      }
      emit(AuthFailure(_mapRegisterFailureMessage(failure)));
      emit(AuthUnauthenticated());
    }, (session) async => _emitAfterAuth(emit, session));
  }

  Future<void> _onLogout(
    AuthLogoutRequested event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    await _authRepo.logout();
    emit(AuthLoggedOut());
  }

  Future<void> _onDeleteAccount(
    AuthDeleteAccountRequested event,
    Emitter<AuthState> emit,
  ) async {
    final previous = state;
    emit(AuthLoading());
    final res = await _authRepo.deleteAccount();
    await res.fold((failure) async {
      emit(
        AuthDeleteAccountFailure(
          failure is UnauthorizedFailure
              ? 'انتهت الجلسة، سجّل الدخول ثم حاول مرة أخرى'
              : _mapFailureMessage(failure),
        ),
      );
      // الحساب ما زال قائمًا: نعيد حالة الدخول كما كانت.
      if (previous is AuthAuthenticated) {
        emit(AuthAuthenticated(previous.session));
      } else {
        final session = await _authRepo.readPersistedSessionMeta();
        emit(
          session != null ? AuthAuthenticated(session) : AuthUnauthenticated(),
        );
      }
    }, (_) async => emit(AuthAccountDeleted()));
  }

  Future<void> _onForgot(
    AuthForgotPasswordSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final identifier = normalizeAuthIdentifier(event.identifier);
    if (identifier == null || identifier.isEmpty) {
      emit(AuthFailure('تأكد من صحة رقم الهاتف أو البريد الإلكتروني'));
      return;
    }
    final res = await _authRepo.forgotPassword(identifier: identifier);
    await res.fold(
      (failure) async => emit(AuthFailure(_mapFailureMessage(failure))),
      (_) async => emit(AuthForgotOtpSentNotice()),
    );
  }

  Future<void> _onOtp(AuthOtpVerified event, Emitter<AuthState> emit) async {
    emit(AuthLoading());
    final identifier = normalizeAuthIdentifier(event.identifier);
    if (identifier == null || identifier.isEmpty) {
      emit(AuthFailure('تأكد من صحة رقم الهاتف أو البريد الإلكتروني'));
      return;
    }
    final res = await _authRepo.verifyOtpForReset(
      identifier: identifier,
      code: event.code.trim(),
    );
    await res.fold(
      (failure) async => emit(AuthFailure(_mapFailureMessage(failure))),
      (resetToken) async => emit(AuthReadyToChooseNewPassword(resetToken)),
    );
  }

  Future<void> _onReset(
    AuthPasswordResetSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final res = await _authRepo.resetPasswordWithToken(
      resetToken: event.resetToken,
      newPassword: event.newPassword,
    );
    await res.fold(
      (failure) async => emit(AuthFailure(_mapFailureMessage(failure))),
      (_) async => emit(AuthPasswordResetFinishedNotice()),
    );
  }

  Future<void> _onCompleteEmail(
    AuthCompleteEmailSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    emit(AuthLoading());
    final res = await _authRepo.completeProfileEmail(email: event.email);
    await res.fold((failure) async {
      emit(AuthFailure(_mapFailureMessage(failure)));
      emit(AuthNeedsEmailCompletion(event.session));
    }, (session) async => emit(AuthAuthenticated(session)));
  }

  Future<void> _onCompleteEmailSkipped(
    AuthCompleteEmailSkipped event,
    Emitter<AuthState> emit,
  ) async {
    await _preferences.setEmailCompletionPromptDismissed(
      event.session.userId,
      true,
    );
    emit(AuthAuthenticated(event.session));
  }

  // Email verification runs while signed in. Its states are one-off notices:
  // put the signed-in state back afterwards, or the whole app (menu, SOS,
  // donor phones) treats the user as signed out.
  void _restoreSignedIn(
    AuthState previous,
    Emitter<AuthState> emit, [
    Failure? failure,
  ]) {
    if (previous is AuthAuthenticated && failure is! UnauthorizedFailure) {
      emit(AuthAuthenticated(previous.session));
    }
  }

  Future<void> _onSendEmailVerification(
    AuthSendEmailVerificationRequested event,
    Emitter<AuthState> emit,
  ) async {
    final previous = state;
    emit(AuthLoading());
    final res = await _authRepo.sendEmailVerification();
    res.fold(
      (failure) {
        emit(AuthFailure(_mapFailureMessage(failure)));
        _restoreSignedIn(previous, emit, failure);
      },
      (_) {
        emit(AuthEmailVerificationSent());
        _restoreSignedIn(previous, emit);
      },
    );
  }

  Future<void> _onVerifyEmail(
    AuthVerifyEmailSubmitted event,
    Emitter<AuthState> emit,
  ) async {
    final previous = state;
    emit(AuthLoading());
    final res = await _authRepo.verifyEmail(code: event.code);
    res.fold(
      (failure) {
        emit(AuthFailure(_mapFailureMessage(failure)));
        _restoreSignedIn(previous, emit, failure);
      },
      (session) {
        emit(AuthEmailVerifiedSuccess());
        emit(AuthAuthenticated(session));
      },
    );
  }

  Future<void> _onSessionExpired(
    AuthSessionExpired event,
    Emitter<AuthState> emit,
  ) async {
    await _authRepo.logout();
    emit(AuthSessionEnded());
  }

  /// A password login for an account that only has Google.
  static const useGoogleSignInMessage =
      'هذا الحساب يدخل بجوجل. استخدم «المتابعة بجوجل»، '
      'أو عيّن كلمة مرور من «نسيت كلمة المرور».';

  /// Server messages are English (e.g. "Invalid credentials"); show them only
  /// when they are already Arabic, otherwise use the Arabic fallback.
  static String _arabicOr(String? message, String fallback) =>
      message != null && RegExp(r'[\u0600-\u06FF]').hasMatch(message)
      ? message
      : fallback;

  static String _mapFailureMessage(Failure f) => switch (f) {
    UnauthorizedFailure(:final message) => _arabicOr(
      message,
      'رقم الهاتف أو البريد أو كلمة المرور غير صحيحة',
    ),
    ForbiddenFailure(:final apiCode, :final message) =>
      apiCode == 'BLOCKED'
          ? _arabicOr(message, 'تم حظر حسابك. يُرجى التواصل مع الدعم.')
          : _arabicOr(message, 'تم رفض الطلب'),
    ValidationFailure(:final message) => _arabicOr(
      message,
      'تأكد من صحة البيانات المدخلة',
    ),
    ThrottledFailure(:final message) => _arabicOr(
      message,
      'تم تجاوز الحد المسموح، حاول لاحقًا',
    ),
    ServerFailure() => 'خطأ في الخادم، حاول لاحقًا',
    OffLineFailure() => 'لا يوجد إنترنت',
    _ => getFailureMessage(f),
  };

  static String _mapRegisterFailureMessage(Failure f) {
    // 409 only: a 400 is a validation problem and must show its own message.
    if (f is ConflictFailure) {
      return 'هذا الرقم أو البريد مسجّل مسبقًا. سجّل الدخول أو استخدم «نسيت كلمة المرور».';
    }
    return _mapFailureMessage(f);
  }

  @override
  Future<void> close() {
    _sessionLifecycle.removeSessionExpiredListener(_expiredListener);
    return super.close();
  }
}

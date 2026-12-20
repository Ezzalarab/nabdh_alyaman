import 'package:equatable/equatable.dart';

import '../../../domain/entities/auth_session.dart';
import '../../../domain/entities/google_sign_in.dart';

abstract class AuthState extends Equatable {
  @override
  List<Object?> get props => [];
}

class AuthInitial extends AuthState {}

class AuthLoading extends AuthState {}

class AuthAuthenticated extends AuthState {
  AuthAuthenticated(this.session);
  final AuthenticatedSession session;

  @override
  List<Object?> get props => [session];
}

/// Legacy account without email — optional completion prompt.
class AuthNeedsEmailCompletion extends AuthState {
  AuthNeedsEmailCompletion(this.session);
  final AuthenticatedSession session;

  @override
  List<Object?> get props => [session];
}

class AuthUnauthenticated extends AuthState {}

/// Signed out because the user chose to log out.
class AuthLoggedOut extends AuthUnauthenticated {}

/// Signed out because the server rejected the session (expired / revoked),
/// not because the user tapped logout. The app returns to the home page.
class AuthSessionEnded extends AuthUnauthenticated {}

/// Signed out because the user deleted their account.
class AuthAccountDeleted extends AuthUnauthenticated {}

/// Account deletion failed; the session is still valid.
class AuthDeleteAccountFailure extends AuthState {
  AuthDeleteAccountFailure(this.message);
  final String message;

  @override
  List<Object?> get props => [message];
}

class AuthFailure extends AuthState {
  AuthFailure(this.message, {this.needsForgotPasswordRedirect = false});
  final String message;
  final bool needsForgotPasswordRedirect;

  @override
  List<Object?> get props => [message, needsForgotPasswordRedirect];
}

/// Forgot-password OTP request accepted — show OTP step.
class AuthForgotOtpSentNotice extends AuthState {}

/// OTP verified — UI prompts for new password (uses [resetToken]).
class AuthReadyToChooseNewPassword extends AuthState {
  AuthReadyToChooseNewPassword(this.resetToken);
  final String resetToken;

  @override
  List<Object?> get props => [resetToken];
}

/// Password reset succeeded — navigate to sign-in.
class AuthPasswordResetFinishedNotice extends AuthState {}

/// Email verification OTP sent to registered address.
class AuthEmailVerificationSent extends AuthState {}

/// Email address verified successfully.
class AuthEmailVerifiedSuccess extends AuthState {}

/// The server says this account was imported and can be claimed
/// (`ACCOUNT_CLAIMABLE` from login/register). The UI opens the claim screen.
class AuthClaimRequired extends AuthState {
  AuthClaimRequired({required this.identifier, this.message, this.claim});
  final String identifier;
  final String? message;

  /// `register` or `forgot_password` as sent by the server.
  final String? claim;

  @override
  List<Object?> get props => [identifier, message, claim];
}

/// A Google user with no account yet: the UI opens the complete-profile page.
class AuthNeedsGoogleProfile extends AuthState {
  AuthNeedsGoogleProfile(this.draft);
  final GoogleProfileDraft draft;

  @override
  List<Object?> get props => [draft];
}

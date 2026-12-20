import 'package:flutter/foundation.dart';
import 'package:google_sign_in/google_sign_in.dart';

import '../config/app_config.dart';
import '../error/failures.dart';

/// The device side of Google sign-in (Android only for now).
abstract class GoogleIdentity {
  /// Opens the account picker; null when the user closes it.
  Future<String?> idToken();

  /// So the next sign-in asks which account again. Never throws.
  Future<void> signOut();
}

/// Whether this build can offer Google at all; the app-config flag
/// `google_signin_enabled` decides whether it does.
bool get googleSignInSupported =>
    !kIsWeb &&
    defaultTargetPlatform == TargetPlatform.android &&
    AppConfig.googleServerClientId.isNotEmpty;

class GoogleSignInIdentity implements GoogleIdentity {
  Future<void>? _initialized;

  Future<void> _ensureInitialized() {
    return _initialized ??= GoogleSignIn.instance
        .initialize(serverClientId: AppConfig.googleServerClientId)
        .catchError((Object e) {
          _initialized = null; // let the next tap try again
          throw e;
        });
  }

  @override
  Future<String?> idToken() async {
    try {
      await _ensureInitialized();
      final account = await GoogleSignIn.instance.authenticate();
      final token = account.authentication.idToken;
      if (token == null || token.isEmpty) throw _failure;
      return token;
    } on GoogleSignInException catch (e) {
      if (e.code == GoogleSignInExceptionCode.canceled) return null;
      debugPrint('Google sign-in failed: ${e.code} ${e.description}');
      throw _failure;
    }
  }

  @override
  Future<void> signOut() async {
    if (!googleSignInSupported) return;
    try {
      await _ensureInitialized();
      await GoogleSignIn.instance.signOut();
    } catch (e) {
      debugPrint('Google sign-out failed: $e');
    }
  }

  static Failure get _failure => ValidationFailure(
    message:
        'تعذّر الدخول بجوجل. تأكد من وجود حساب جوجل في الجهاز ثم أعد المحاولة.',
  );
}

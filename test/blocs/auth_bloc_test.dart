import 'package:bloc_test/bloc_test.dart';
import 'package:dartz/dartz.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/domain/entities/auth_session.dart';
import 'package:nabdh_alyaman/domain/entities/donor_registration_params.dart';
import 'package:nabdh_alyaman/domain/entities/google_sign_in.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_event.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_state.dart';
import '../helpers/fake_auth_repo.dart';
import '../helpers/fake_preferences.dart';

void main() {
  late FakeAuthRepo authRepo;
  late SessionLifecycle sessionLifecycle;
  late FakePreferences preferences;

  setUp(() {
    authRepo = FakeAuthRepo();
    sessionLifecycle = SessionLifecycle();
    preferences = FakePreferences();
  });

  AuthBloc buildBloc() => AuthBloc(
    authRepo: authRepo,
    sessionLifecycle: sessionLifecycle,
    preferences: preferences,
  );

  const session = AuthenticatedSession(
    userId: '1',
    role: 'DONOR',
    phone: '967771234567',
  );

  blocTest<AuthBloc, AuthState>(
    'AuthCheckRequested restores persisted session',
    build: buildBloc,
    act: (bloc) => bloc.add(AuthCheckRequested()),
    wait: const Duration(milliseconds: 100),
    expect: () => [AuthLoading(), AuthAuthenticated(session)],
    setUp: () {
      authRepo.persistedSession = session;
    },
  );

  blocTest<AuthBloc, AuthState>(
    'AuthCheckRequested without session emits unauthenticated',
    build: buildBloc,
    act: (bloc) => bloc.add(AuthCheckRequested()),
    wait: const Duration(milliseconds: 100),
    expect: () => [AuthLoading(), AuthUnauthenticated()],
  );

  blocTest<AuthBloc, AuthState>(
    'AuthCheckRequested with emailMissing shows completion prompt',
    build: buildBloc,
    act: (bloc) => bloc.add(AuthCheckRequested()),
    wait: const Duration(milliseconds: 100),
    expect: () => [AuthLoading(), isA<AuthNeedsEmailCompletion>()],
    setUp: () {
      authRepo.persistedSession = session.copyWith(emailMissing: true);
    },
  );

  blocTest<AuthBloc, AuthState>(
    'login BLOCKED shows Arabic message',
    build: buildBloc,
    act: (bloc) => bloc.add(
      AuthLoginSubmitted(identifier: '967771234567', password: 'secret'),
    ),
    expect: () => [
      AuthLoading(),
      isA<AuthFailure>().having((s) => s.message, 'message', contains('حظر')),
      AuthUnauthenticated(),
    ],
    setUp: () {
      authRepo.loginResult = Left(
        ForbiddenFailure(apiCode: 'BLOCKED', message: 'تم حظر حسابك'),
      );
    },
  );

  blocTest<AuthBloc, AuthState>(
    'register 409 conflict suggests sign-in or forgot password',
    build: buildBloc,
    act: (bloc) => bloc.add(
      AuthRegisterDonorSubmitted(
        const DonorRegistrationParams(
          fullName: 'Test',
          phone: '967771234567',
          email: 'test@example.com',
          password: 'secret12',
          bloodType: 'O+',
          gender: 'MALE',
          stateId: 1,
          districtId: 1,
          locationId: 1,
        ),
      ),
    ),
    expect: () => [
      AuthLoading(),
      isA<AuthFailure>().having((s) => s.message, 'message', contains('مسجّل')),
      AuthUnauthenticated(),
    ],
    setUp: () {
      authRepo.registerResult = Left(ConflictFailure());
    },
  );

  blocTest<AuthBloc, AuthState>(
    'NEEDS_FIREBASE_PASSWORD sets forgot-password redirect flag',
    build: buildBloc,
    act: (bloc) => bloc.add(
      AuthLoginSubmitted(identifier: '967771234567', password: 'secret'),
    ),
    expect: () => [
      AuthLoading(),
      isA<AuthFailure>().having(
        (s) => s.needsForgotPasswordRedirect,
        'redirect',
        true,
      ),
      AuthUnauthenticated(),
    ],
    setUp: () {
      authRepo.loginResult = Left(
        ForbiddenFailure(apiCode: 'NEEDS_FIREBASE_PASSWORD'),
      );
    },
  );

  blocTest<AuthBloc, AuthState>(
    'forgot password accepts email identifier',
    build: buildBloc,
    act: (bloc) => bloc.add(AuthForgotPasswordSubmitted('user@example.com')),
    expect: () => [AuthLoading(), AuthForgotOtpSentNotice()],
  );

  blocTest<AuthBloc, AuthState>(
    'server-side session expiry emits AuthSessionEnded (not a plain logout)',
    build: buildBloc,
    seed: () => AuthAuthenticated(session),
    act: (_) => sessionLifecycle.notifySessionExpired(),
    wait: const Duration(milliseconds: 100),
    expect: () => [isA<AuthSessionEnded>()],
  );

  blocTest<AuthBloc, AuthState>(
    'user logout emits plain AuthUnauthenticated',
    build: buildBloc,
    seed: () => AuthAuthenticated(session),
    act: (bloc) => bloc.add(AuthLogoutRequested()),
    wait: const Duration(milliseconds: 100),
    expect: () => [
      AuthLoading(),
      isA<AuthUnauthenticated>().having(
        (s) => s is AuthSessionEnded,
        'is session ended',
        false,
      ),
    ],
  );

  blocTest<AuthBloc, AuthState>(
    'login ACCOUNT_CLAIMABLE opens the claim flow for that identifier',
    build: buildBloc,
    act: (bloc) => bloc.add(
      AuthLoginSubmitted(identifier: '771234567', password: 'secret'),
    ),
    expect: () => [
      AuthLoading(),
      AuthClaimRequired(
        identifier: '967771234567',
        message: 'لدينا بياناتك كمتبرع.',
        claim: 'register',
      ),
      AuthUnauthenticated(),
    ],
    setUp: () {
      authRepo.loginResult = Left(
        ForbiddenFailure(
          apiCode: 'ACCOUNT_CLAIMABLE',
          claim: 'register',
          message: 'لدينا بياناتك كمتبرع.',
        ),
      );
    },
  );

  blocTest<AuthBloc, AuthState>(
    'register 409 ACCOUNT_CLAIMABLE opens the claim flow with the phone',
    build: buildBloc,
    act: (bloc) => bloc.add(
      AuthRegisterDonorSubmitted(
        const DonorRegistrationParams(
          fullName: 'Test',
          phone: '967771234567',
          email: 'test@example.com',
          password: 'secret12',
          bloodType: 'O+',
          gender: 'MALE',
          stateId: 1,
          districtId: 1,
          locationId: 1,
        ),
      ),
    ),
    expect: () => [
      AuthLoading(),
      isA<AuthClaimRequired>()
          .having((s) => s.identifier, 'identifier', '967771234567')
          .having((s) => s.claim, 'claim', 'forgot_password'),
      AuthUnauthenticated(),
    ],
    setUp: () {
      authRepo.registerResult = Left(
        ConflictFailure(apiCode: 'ACCOUNT_CLAIMABLE', claim: 'forgot_password'),
      );
    },
  );

  blocTest<AuthBloc, AuthState>(
    'AuthClaimCompleted adopts the claimed session',
    build: buildBloc,
    act: (bloc) => bloc.add(AuthClaimCompleted(session)),
    wait: const Duration(milliseconds: 100),
    expect: () => [AuthAuthenticated(session)],
  );
  blocTest<AuthBloc, AuthState>(
    'sending an email code keeps the user signed in',
    build: buildBloc,
    seed: () => AuthAuthenticated(session),
    act: (bloc) => bloc.add(AuthSendEmailVerificationRequested()),
    wait: const Duration(milliseconds: 100),
    verify: (bloc) => expect(bloc.state, AuthAuthenticated(session)),
  );

  blocTest<AuthBloc, AuthState>(
    'a rejected email code keeps the user signed in',
    build: buildBloc,
    seed: () => AuthAuthenticated(session),
    act: (bloc) => bloc.add(AuthVerifyEmailSubmitted('000000')),
    wait: const Duration(milliseconds: 100),
    verify: (bloc) => expect(bloc.state, AuthAuthenticated(session)),
    setUp: () => authRepo.verifyEmailResult = Left(ValidationFailure()),
  );

  group('Google sign-in', () {
    const draft = GoogleProfileDraft(
      registrationToken: 'reg',
      email: 'a@gmail.com',
      fullName: 'Ali',
    );

    blocTest<AuthBloc, AuthState>(
      'existing account signs in',
      build: buildBloc,
      act: (bloc) => bloc.add(GoogleSignInRequested()),
      setUp: () => authRepo.googleResult = const Right(GoogleSignedIn(session)),
      expect: () => [AuthLoading(), AuthAuthenticated(session)],
    );

    blocTest<AuthBloc, AuthState>(
      'new user needs a profile',
      build: buildBloc,
      act: (bloc) => bloc.add(GoogleSignInRequested()),
      setUp: () =>
          authRepo.googleResult = const Right(GoogleNeedsProfile(draft)),
      expect: () => [
        AuthLoading(),
        AuthNeedsGoogleProfile(draft),
        AuthUnauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'closing the account picker shows no error',
      build: buildBloc,
      act: (bloc) => bloc.add(GoogleSignInRequested()),
      expect: () => [AuthLoading(), AuthUnauthenticated()],
    );

    blocTest<AuthBloc, AuthState>(
      'claimable record offers the forgot-password route',
      build: buildBloc,
      act: (bloc) => bloc.add(GoogleSignInRequested()),
      setUp: () => authRepo.googleResult = Left(
        ForbiddenFailure(
          apiCode: 'ACCOUNT_CLAIMABLE',
          message: 'لدينا بياناتك',
        ),
      ),
      expect: () => [
        AuthLoading(),
        AuthFailure('لدينا بياناتك', needsForgotPasswordRedirect: true),
        AuthUnauthenticated(),
      ],
    );

    blocTest<AuthBloc, AuthState>(
      'password login of a Google-only account says to use Google',
      build: buildBloc,
      act: (bloc) => bloc.add(
        AuthLoginSubmitted(identifier: '967771234567', password: 'secret1'),
      ),
      setUp: () => authRepo.loginResult = Left(
        UnauthorizedFailure(apiCode: 'USE_GOOGLE_SIGNIN', message: 'x'),
      ),
      expect: () => [
        AuthLoading(),
        AuthFailure(AuthBloc.useGoogleSignInMessage),
        AuthUnauthenticated(),
      ],
    );
  });
}

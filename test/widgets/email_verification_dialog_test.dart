import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/domain/entities/auth_session.dart';
import 'package:nabdh_alyaman/domain/entities/donor.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_event.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_state.dart';
import 'package:nabdh_alyaman/presentation/widgets/setting/email_verification_section.dart';

import '../helpers/fake_auth_repo.dart';
import '../helpers/fake_preferences.dart';

void main() {
  testWidgets('email code dialog validates, cancels and confirms', (t) async {
    final repo = FakeAuthRepo()
      ..verifyEmailResult = Left(ValidationFailure())
      ..persistedSession = const AuthenticatedSession(
        userId: '1',
        role: 'DONOR',
      )
      ..sendVerificationResult = const Right(unit);
    final bloc = AuthBloc(
      authRepo: repo,
      sessionLifecycle: SessionLifecycle(),
      preferences: FakePreferences(),
    );
    addTearDown(bloc.close);
    bloc.add(AuthCheckRequested());

    await t.pumpWidget(
      BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          home: Scaffold(
            body: EmailVerificationSection(
              donor: Donor(
                email: 'a@example.com',
                name: 'n',
                phone: '967771234567',
                bloodType: 'A+',
                state: '1',
                district: '1',
                neighborhood: '',
              ),
            ),
          ),
        ),
      ),
    );
    final title = find.textContaining('أدخل رمز التحقق المرسل');

    await t.tap(find.text('إرسال رمز التحقق'));
    await t.pumpAndSettle();
    expect(title, findsOneWidget);
    expect(bloc.state, isA<AuthAuthenticated>());

    await t.tap(find.text('تأكيد'));
    await t.pumpAndSettle();
    expect(find.text('رمز غير صالح'), findsOneWidget);

    await t.tap(find.text('إلغاء'));
    await t.pumpAndSettle();
    expect(title, findsNothing);
    expect(bloc.state, isA<AuthAuthenticated>());

    await t.tap(find.text('إرسال رمز التحقق'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), '123456');
    await t.tap(find.text('تأكيد'));
    await t.pumpAndSettle();
    expect(title, findsNothing);
  });
}

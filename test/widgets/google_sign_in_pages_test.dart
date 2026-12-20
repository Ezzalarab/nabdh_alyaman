import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/extensions/extension.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/data/models/cached_location_row.dart';
import 'package:nabdh_alyaman/di.dart' as di;
import 'package:nabdh_alyaman/domain/entities/claim.dart';
import 'package:nabdh_alyaman/domain/entities/google_sign_in.dart';
import 'package:nabdh_alyaman/domain/repositories/auth_repo.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_state.dart';
import 'package:nabdh_alyaman/presentation/blocs/identify/identify_cubit.dart';
import 'package:nabdh_alyaman/presentation/pages/google_complete_profile_page.dart';
import 'package:nabdh_alyaman/presentation/pages/sign_up_page.dart';

import 'package:nabdh_alyaman/presentation/resources/strings_manager.dart';

import '../helpers/fake_auth_repo.dart';
import '../helpers/fake_preferences.dart';

class _FakeLoader implements LocationsLoader {
  @override
  Future<void> refresh() async {}

  @override
  Future<List<CachedLocationState>> loadStates() async => const [
    CachedLocationState(stateId: 1, nameAr: 'صنعاء'),
  ];

  @override
  Future<List<CachedLocationDistrict>> loadDistricts(int stateId) async =>
      const [
        CachedLocationDistrict(districtId: 2, stateId: 1, nameAr: 'السبعين'),
      ];
}

Future<AuthBloc> _pump(
  WidgetTester tester,
  FakeAuthRepo repo,
  Widget page,
) async {
  di.gi.registerSingleton<LocationsLoader>(_FakeLoader());
  di.gi.registerSingleton<AuthRepo>(repo);
  di.gi.registerFactory(() => IdentifyCubit(authRepo: repo));
  addTearDown(() => di.gi.reset());
  tester.view.physicalSize = const Size(800, 2000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final auth = AuthBloc(
    authRepo: repo,
    sessionLifecycle: SessionLifecycle(),
    preferences: FakePreferences(),
  );
  addTearDown(auth.close);
  await tester.pumpWidget(
    BlocProvider.value(
      value: auth,
      child: MaterialApp(home: page),
    ),
  );
  await tester.pumpAndSettle();
  return auth;
}

Future<void> _tapText(WidgetTester tester, String text) async {
  await tester.tap(find.text(text).last);
  await tester.pumpAndSettle();
}

Future<void> _fillProfileAndLocation(WidgetTester tester) async {
  await _tapText(tester, AppStrings.signUpBloodTypeHint);
  await _tapText(tester, 'O+'.bloodLtr);
  await _tapText(tester, AppStrings.signUpNextButton);
  await _tapText(tester, 'المحافظة');
  await _tapText(tester, 'صنعاء');
  await _tapText(tester, 'المديرية');
  await _tapText(tester, 'السبعين');
}

void main() {
  testWidgets('a new Google user completes phone, blood type and area', (
    tester,
  ) async {
    final repo = FakeAuthRepo()
      ..identifyResult = const Right(
        IdentifyResult(next: IdentifyNext.register),
      );
    final auth = await _pump(
      tester,
      repo,
      const GoogleCompleteProfilePage(
        draft: GoogleProfileDraft(
          registrationToken: 'reg',
          email: 'a@gmail.com',
          fullName: 'أحمد علي',
        ),
      ),
    );

    expect(find.text('a@gmail.com'), findsOneWidget);
    // The phone is required.
    await _tapText(tester, AppStrings.signUpNextButton);
    expect(repo.identifyCalls, isEmpty);

    await tester.enterText(find.byType(TextFormField).at(1), '771234567');
    await _tapText(tester, AppStrings.signUpNextButton);
    expect(find.text('أحمد علي'), findsOneWidget);
    await _fillProfileAndLocation(tester);
    await _tapText(tester, AppStrings.signUpCreateButton);

    final sent = repo.googleCompleteCalls.single;
    expect(sent.registrationToken, 'reg');
    expect(sent.phone, '967771234567');
    expect(sent.fullName, 'أحمد علي');
    expect(sent.bloodType, 'O+');
    expect((sent.stateId, sent.districtId), (1, 2));
    expect(auth.state, isA<AuthAuthenticated>());
  });

  testWidgets('a phone that already has an account stops at the first step', (
    tester,
  ) async {
    final repo = FakeAuthRepo()
      ..identifyResult = const Right(IdentifyResult(next: IdentifyNext.login));
    await _pump(
      tester,
      repo,
      const GoogleCompleteProfilePage(
        draft: GoogleProfileDraft(registrationToken: 'r', email: 'a@gmail.com'),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(1), '771234567');
    await _tapText(tester, AppStrings.signUpNextButton);

    expect(find.textContaining('مسجّل مسبقًا'), findsOneWidget);
    expect(find.text('a@gmail.com'), findsOneWidget);
  });

  testWidgets('email sign-up still walks its three steps', (tester) async {
    final repo = FakeAuthRepo()
      ..identifyResult = const Right(
        IdentifyResult(next: IdentifyNext.register),
      );
    // The save is refused so that the test stays on this page.
    repo.registerResult = Left(ValidationFailure(message: 'مرفوض'));
    await _pump(tester, repo, const SignUpPage());
    // No client ID in tests: the Google button is not offered.
    expect(find.text('المتابعة بجوجل'), findsNothing);

    await tester.enterText(find.byType(TextFormField).at(0), '771234567');
    await tester.enterText(find.byType(TextFormField).at(1), 'a@x.com');
    await tester.enterText(find.byType(TextFormField).at(2), 'secret12');
    await _tapText(tester, AppStrings.signUpNextButton);
    await tester.enterText(find.byType(TextFormField).at(0), 'أحمد علي');
    await _fillProfileAndLocation(tester);
    await _tapText(tester, AppStrings.signUpCreateButton);

    final sent = repo.registerCalls.single;
    expect(sent.phone, '967771234567');
    expect(sent.email, 'a@x.com');
    expect(sent.bloodType, 'O+');
    expect((sent.stateId, sent.districtId), (1, 2));
  });
}

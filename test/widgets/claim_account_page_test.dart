import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/data/models/cached_location_row.dart';
import 'package:nabdh_alyaman/di.dart' as di;
import 'package:nabdh_alyaman/domain/entities/claim.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/claim/claim_bloc.dart';
import 'package:nabdh_alyaman/presentation/pages/claim_account_page.dart';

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

ClaimLookup _lookup(ClaimVerification v) => ClaimLookup(
  claimable: true,
  verification: v,
  masked: v == ClaimVerification.none ? null : 'a***@x.com',
  prefill: const ClaimPrefill(
    fullName: 'أحمد علي',
    bloodType: 'O+',
    gender: 'MALE',
    localityText: 'الحي الشمالي',
    stateId: 1,
    districtId: 2,
  ),
);

Future<FakeAuthRepo> _pump(
  WidgetTester tester, {
  Either<Failure, ClaimLookup>? lookup,
  Either<Failure, ClaimLookup>? start,
  Either<Failure, ClaimVerified>? verify,
  String initial = '771234567',
}) async {
  if (di.gi.isRegistered<LocationsLoader>()) {
    di.gi.unregister<LocationsLoader>();
  }
  di.gi.registerSingleton<LocationsLoader>(_FakeLoader());
  addTearDown(() => di.gi.reset());
  tester.view.physicalSize = const Size(800, 3000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = FakeAuthRepo();
  if (lookup != null) repo.claimLookupResult = lookup;
  if (start != null) repo.claimStartResult = start;
  if (verify != null) repo.claimVerifyResult = verify;
  final auth = AuthBloc(
    authRepo: repo,
    sessionLifecycle: SessionLifecycle(),
    preferences: FakePreferences(),
  );
  await tester.pumpWidget(
    BlocProvider.value(
      value: auth,
      child: MaterialApp(
        home: ClaimAccountPage(
          initialIdentifier: initial,
          bloc: ClaimBloc(authRepo: repo),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
  return repo;
}

void main() {
  testWidgets('shows stored data prefilled and the code notice', (
    tester,
  ) async {
    await _pump(tester, lookup: Right(_lookup(ClaimVerification.email)));
    expect(find.text(claimTitle), findsOneWidget);
    expect(find.byKey(const Key('claim_code')), findsOneWidget);
    expect(find.byKey(const Key('claim_code_notice')), findsOneWidget);
    // Email is on the record, so it is not asked for again.
    expect(find.byKey(const Key('claim_email')), findsNothing);
  });

  testWidgets('no verification: no code field, email is required', (
    tester,
  ) async {
    await _pump(tester, lookup: Right(_lookup(ClaimVerification.none)));
    expect(find.byKey(const Key('claim_code')), findsNothing);
    expect(find.byKey(const Key('claim_email')), findsOneWidget);
  });

  testWidgets('invalid form does not call the server', (tester) async {
    final repo = await _pump(
      tester,
      lookup: Right(_lookup(ClaimVerification.email)),
    );
    await tester.tap(find.text('التالي'));
    await tester.pump();
    expect(find.text('أدخل الرمز المكوّن من 6 أرقام'), findsOneWidget);
    expect(find.text('كلمة المرور 6 أحرف على الأقل'), findsOneWidget);
    expect(repo.claimCompleteCalls, isEmpty);
  });

  testWidgets('not claimable offers forgot-password and sign-up', (
    tester,
  ) async {
    await _pump(tester, lookup: const Right(ClaimLookup.notClaimable()));
    expect(find.byKey(const Key('claim_not_found')), findsOneWidget);
    expect(find.text('نسيت كلمة المرور'), findsOneWidget);
    expect(find.text('إنشاء حساب جديد'), findsOneWidget);
  });

  testWidgets('valid form sends edited data + code to claim/complete', (
    tester,
  ) async {
    final repo = await _pump(
      tester,
      lookup: Right(_lookup(ClaimVerification.email)),
    );
    // A failing reply keeps the test from navigating to the (DI-heavy) home page.
    repo.claimCompleteResult = Left(ValidationFailure(message: 'Invalid code'));
    await tester.enterText(find.byKey(const Key('claim_code')), '123456');
    await tester.enterText(find.byKey(const Key('claim_password')), 'secret12');
    await tester.enterText(find.byKey(const Key('claim_confirm')), 'secret12');
    await tester.tap(find.text('التالي'));
    await tester.pump();
    expect(find.text('أحمد علي'), findsOneWidget);
    await tester.enterText(find.byKey(const Key('claim_name')), 'أحمد محمد');
    await tester.tap(find.text('التالي'));
    await tester.pump();
    expect(find.text('الحي الشمالي'), findsOneWidget);
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('إكمال وتسجيل الدخول'));
    await tester.pump();
    await tester.pump();
    final p = repo.claimCompleteCalls.single;
    expect(p.identifier, '967771234567');
    expect(p.code, '123456');
    expect(p.fullName, 'أحمد محمد');
    expect(p.bloodType, 'O+');
    expect(p.gender, 'MALE');
    expect(p.stateId, 1);
    expect(p.districtId, 2);
    expect(p.email, isNull);
    expect(p.password, 'secret12');
    await tester.pump();
    expect(find.text('تأكد من صحة الرمز والبيانات المدخلة'), findsOneWidget);
    // The form stays so the user can go back and fix the code.
    expect(find.byKey(const Key('claim_locality')), findsOneWidget);
  });

  testWidgets('new server: nothing personal shown until the code is verified', (
    tester,
  ) async {
    final repo = await _pump(
      tester,
      start: const Right(
        ClaimLookup(
          claimable: true,
          verification: ClaimVerification.email,
          masked: 'a***@x.com',
        ),
      ),
      verify: const Right(
        ClaimVerified(
          claimToken: 'tok',
          prefill: ClaimPrefill(
            fullName: 'أحمد علي',
            bloodType: 'O+',
            gender: 'MALE',
            stateId: 1,
            districtId: 2,
          ),
        ),
      ),
    );
    expect(find.byKey(const Key('claim_code_notice')), findsOneWidget);
    expect(find.text('أحمد علي'), findsNothing);
    expect(find.byKey(const Key('claim_name')), findsNothing);

    await tester.enterText(find.byKey(const Key('claim_code')), '123456');
    await tester.tap(find.byKey(const Key('claim_verify')));
    await tester.pump();
    await tester.pump();
    // Code was consumed by verify: the form no longer asks for it.
    expect(find.byKey(const Key('claim_code')), findsNothing);

    repo.claimCompleteResult = Left(ValidationFailure(message: 'x'));
    await tester.enterText(find.byKey(const Key('claim_password')), 'secret12');
    await tester.enterText(find.byKey(const Key('claim_confirm')), 'secret12');
    await tester.tap(find.text('التالي'));
    await tester.pump();
    expect(find.text('أحمد علي'), findsOneWidget);
    await tester.tap(find.text('التالي'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 300));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('إكمال وتسجيل الدخول'));
    await tester.pump();
    await tester.pump();
    final p = repo.claimCompleteCalls.single;
    expect(p.claimToken, 'tok');
    expect(p.code, isNull);
  });
}

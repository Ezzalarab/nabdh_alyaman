import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/phone_hidden_message.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/data/models/donor_search_result.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/widgets/search/doner_card_body.dart';

import '../helpers/fake_auth_repo.dart';
import '../helpers/fake_preferences.dart';

void main() {
  group('DonorSearchResult.phoneHiddenReason', () {
    test('is parsed when phone is null', () {
      final d = DonorSearchResult.fromJson({
        'userId': 5,
        'fullName': 'A',
        'bloodType': 'O+',
        'phone': null,
        'phoneHiddenReason': 'DAILY_LIMIT',
      }).toDonor();
      expect(d.phone, '');
      expect(d.phoneHiddenReason, 'DAILY_LIMIT');
    });

    test('absent key is null (old server) and does not crash', () {
      final d = DonorSearchResult.fromJson({
        'userId': 5,
        'fullName': 'A',
        'bloodType': 'O+',
      }).toDonor();
      expect(d.phoneHiddenReason, isNull);
    });

    test('is ignored when a phone is present', () {
      final d = DonorSearchResult.fromJson({
        'userId': 5,
        'fullName': 'A',
        'bloodType': 'O+',
        'phone': '967771234567',
        'phoneHiddenReason': 'DAILY_LIMIT',
      }).toDonor();
      expect(d.phoneHiddenReason, isNull);
    });
  });

  group('phoneHiddenMessage', () {
    test('daily limit differs for guest and signed-in user', () {
      expect(
        phoneHiddenMessage('DAILY_LIMIT', signedIn: false),
        'وصلت للحد المسموح للزوار، سجّل الدخول لمتابعة عرض الأرقام',
      );
      expect(
        phoneHiddenMessage('DAILY_LIMIT', signedIn: true),
        'وصلت للحد اليومي لعرض الأرقام، حاول غدًا',
      );
    });

    test('restricted and unknown reasons have Arabic text', () {
      expect(
        phoneHiddenMessage('RESTRICTED', signedIn: true),
        contains('مقيَّد'),
      );
      expect(
        phoneHiddenMessage('SOMETHING_NEW', signedIn: true),
        'رقم هاتف هذا المتبرع غير متاح',
      );
      expect(
        phoneHiddenMessage(null, signedIn: false),
        'رقم هاتف هذا المتبرع غير متاح',
      );
    });
  });

  group('DonerCardBody', () {
    Widget host({required String phone, String? reason, String id = '5'}) {
      final bloc = AuthBloc(
        authRepo: FakeAuthRepo(),
        sessionLifecycle: SessionLifecycle(),
        preferences: FakePreferences(),
      );
      return BlocProvider.value(
        value: bloc,
        child: MaterialApp(
          home: Scaffold(
            body: DonerCardBody(
              phone: phone,
              donorId: id,
              phoneHiddenReason: reason,
            ),
          ),
        ),
      );
    }

    testWidgets('hidden phone shows message and no call button', (t) async {
      await t.pumpWidget(host(phone: '', reason: 'DAILY_LIMIT'));
      expect(find.byKey(const Key('phone_hidden_message')), findsOneWidget);
      expect(find.byIcon(Icons.phone), findsNothing);
      expect(find.byKey(const Key('report_donor_button')), findsOneWidget);
      expect(
        find.byKey(const Key('phone_hidden_login_button')),
        findsOneWidget,
      );
    });

    testWidgets('no login button for other hidden reasons', (t) async {
      await t.pumpWidget(host(phone: '', reason: 'RESTRICTED'));
      expect(find.byKey(const Key('phone_hidden_login_button')), findsNothing);
    });

    testWidgets('visible phone shows call buttons', (t) async {
      await t.pumpWidget(host(phone: '967771234567'));
      expect(find.byIcon(Icons.phone), findsOneWidget);
      expect(find.byKey(const Key('phone_hidden_message')), findsNothing);
    });

    testWidgets('guest tapping report is asked to sign in', (t) async {
      await t.pumpWidget(host(phone: '967771234567'));
      await t.tap(find.byKey(const Key('report_donor_button')));
      await t.pump();
      expect(find.text('سجّل الدخول أولًا للإبلاغ عن متبرع'), findsOneWidget);
    });
  });
}

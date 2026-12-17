import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/datasources/remote/email_change_remote.dart';
import 'package:nabdh_alyaman/presentation/pages/email_change/email_change_request_page.dart';

void main() {
  test('pending change parses id, masked email and review time', () {
    final c = PendingEmailChange.fromJson({
      'id': 'abc',
      'newEmailMasked': 'n***@x.com',
      'reviewAfter': '2026-12-20T10:00:00.000Z',
    });
    expect(c?.id, 'abc');
    expect(c?.newEmailMasked, 'n***@x.com');
    expect(c?.reviewAfter, isNotNull);
    expect(PendingEmailChange.fromJson({'newEmailMasked': 'x'}), isNull);
    expect(PendingEmailChange.fromJson('oops'), isNull);
  });

  testWidgets('request page validates phone and email before sending', (
    tester,
  ) async {
    await tester.pumpWidget(
      const MaterialApp(home: EmailChangeRequestPage()),
    );
    await tester.tap(find.text('إرسال الطلب'));
    await tester.pump();
    expect(find.text('أدخل رقم هاتف يمني صحيح'), findsOneWidget);
    expect(find.text('صيغة البريد الإلكتروني غير صحيحة'), findsOneWidget);
  });
}

import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/usecases/blood_request_use_case.dart';
import 'package:nabdh_alyaman/presentation/widgets/blood_request/report_request_sheet.dart';

import '../blocs/blood_request_bloc_test.dart' show FakeBloodRequestRepository;

Widget _host(BloodRequestUseCase useCase, ValueChanged<bool?> onClosed) {
  return MaterialApp(
    home: Builder(
      builder: (context) => Scaffold(
        body: Center(
          child: TextButton(
            onPressed: () async {
              final r = await showModalBottomSheet<bool>(
                context: context,
                isScrollControlled: true,
                builder: (_) =>
                    ReportBloodRequestSheet(requestId: '42', useCase: useCase),
              );
              onClosed(r);
            },
            child: const Text('open'),
          ),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets(
    'send is disabled until a reason is picked, then closes on success',
    (tester) async {
      final repo = FakeBloodRequestRepository()
        ..reportResult = const Right(false);
      bool? closed;
      await tester.pumpWidget(
        _host(BloodRequestUseCase(repository: repo), (r) => closed = r),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();

      final send = find.widgetWithText(FilledButton, 'إرسال البلاغ');
      expect(tester.widget<FilledButton>(send).onPressed, isNull);

      await tester.tap(find.text('طلب وهمي'));
      await tester.pump();
      expect(tester.widget<FilledButton>(send).onPressed, isNotNull);

      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(closed, isTrue);
    },
  );

  testWidgets('shows an Arabic error and stays open on failure', (
    tester,
  ) async {
    final repo = FakeBloodRequestRepository()
      ..reportResult = Left(ThrottledFailure());
    await tester.pumpWidget(
      _host(BloodRequestUseCase(repository: repo), (_) {}),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('محتوى مسيء'));
    await tester.pump();
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال البلاغ'));
    await tester.pumpAndSettle();
    expect(find.text('أرسلت بلاغات كثيرة، حاول لاحقًا'), findsOneWidget);
  });
}

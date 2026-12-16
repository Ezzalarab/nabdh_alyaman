import 'package:dartz/dartz.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/usecases/report_donor_uc.dart';
import 'package:nabdh_alyaman/presentation/widgets/search/report_donor_sheet.dart';

import '../blocs/search_bloc_test.dart' show FakeSearchRepo;

Widget _host(ReportDonorUC useCase, ValueChanged<bool?> onClosed) {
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
                    ReportDonorSheet(donorId: '7', useCase: useCase),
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

void _tall(WidgetTester tester) {
  tester.view.physicalSize = const Size(800, 1800);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
}

Future<void> _openAndPick(WidgetTester tester, String reasonLabel) async {
  _tall(tester);
  await tester.tap(find.text('open'));
  await tester.pumpAndSettle();
  await tester.tap(find.text(reasonLabel));
  await tester.pump();
}

void main() {
  testWidgets(
    'send is disabled until a reason is picked; closes false on success',
    (tester) async {
      final repo = FakeSearchRepo()..reportResult = const Right(false);
      bool? closed;
      _tall(tester);
      await tester.pumpWidget(
        _host(ReportDonorUC(searchRepository: repo), (r) => closed = r),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
      final send = find.widgetWithText(FilledButton, 'إرسال البلاغ');
      expect(tester.widget<FilledButton>(send).onPressed, isNull);

      await tester.tap(find.text('رقم الهاتف خاطئ'));
      await tester.pump();
      expect(tester.widget<FilledButton>(send).onPressed, isNotNull);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(closed, isFalse);
    },
  );

  testWidgets('already reported closes with true', (tester) async {
    final repo = FakeSearchRepo()..reportResult = const Right(true);
    bool? closed;
    await tester.pumpWidget(
      _host(ReportDonorUC(searchRepository: repo), (r) => closed = r),
    );
    await _openAndPick(tester, 'حساب وهمي');
    await tester.tap(find.widgetWithText(FilledButton, 'إرسال البلاغ'));
    await tester.pumpAndSettle();
    expect(closed, isTrue);
  });

  for (final c in <(Failure, String)>[
    (ThrottledFailure(), 'أرسلت بلاغات كثيرة، حاول لاحقًا'),
    (NotFoundFailure(), 'المتبرع غير موجود أو تم حذفه'),
    (UnauthorizedFailure(), 'يجب تسجيل الدخول للإبلاغ عن متبرع'),
    (OffLineFailure(), 'لا يوجد إنترنت'),
  ]) {
    testWidgets('shows Arabic error for ${c.$1.runtimeType} and stays open', (
      tester,
    ) async {
      final repo = FakeSearchRepo()..reportResult = Left(c.$1);
      await tester.pumpWidget(
        _host(ReportDonorUC(searchRepository: repo), (_) {}),
      );
      await _openAndPick(tester, 'سلوك مسيء');
      await tester.tap(find.widgetWithText(FilledButton, 'إرسال البلاغ'));
      await tester.pumpAndSettle();
      expect(find.text(c.$2), findsOneWidget);
      expect(find.byType(ReportDonorSheet), findsOneWidget);
    });
  }
}

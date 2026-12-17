import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/presentation/widgets/blood_request/hospital_form.dart';
import 'package:nabdh_alyaman/presentation/widgets/blood_request/urgency_selector.dart';

void main() {
  test('every stored urgency shows as urgent or replacement', () {
    expect(urgencyLabel('NORMAL'), 'تعويض');
    expect(urgencyLabel('HIGH'), 'عاجل');
    expect(urgencyLabel('CRITICAL'), 'عاجل');
    for (final v in ['NORMAL', 'HIGH', 'CRITICAL']) {
      expect(urgencyLabel(v), isNot(contains('حرج')));
    }
  });

  testWidgets('nothing is chosen at first and each option sends its value', (
    tester,
  ) async {
    String? picked;
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: UrgencySelector(value: null, onChanged: (v) => picked = v),
        ),
      ),
    );

    expect(find.byIcon(Icons.radio_button_checked), findsNothing);
    expect(find.text('المريض يحتاج الدم الآن'), findsOneWidget);
    expect(
      find.text('المريض أُسعف من رصيد المركز، ونحتاج تعويضه'),
      findsOneWidget,
    );

    await tester.tap(find.text('عاجل'));
    expect(picked, 'CRITICAL');
    await tester.tap(find.text('تعويض'));
    expect(picked, 'NORMAL');
  });

  testWidgets('the form asks for the meeting place and has no units field', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: HospitalFormFields(
            hospitalController: TextEditingController(),
            patientController: TextEditingController(),
          ),
        ),
      ),
    );

    expect(
      find.text('المستشفى أو المركز الذي سيتوجه إليه المتبرع *'),
      findsOneWidget,
    );
    expect(find.text('اكتب الاسم كما يعرفه أهل المنطقة'), findsOneWidget);
    expect(find.textContaining('الوحدات'), findsNothing);
  });
}

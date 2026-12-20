import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/presentation/widgets/search/doner_card_details.dart';

Future<Text> _name(WidgetTester tester, {required bool isExpanded}) async {
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: DonerCardDetails(
          donerName: 'عبدالرحمن محمد عبدالله الأهدل',
          donerCity: 'حدة',
          donerPhone: '',
          isExpanded: isExpanded,
        ),
      ),
    ),
  );
  return tester.widget<Text>(find.byKey(const Key('donor_name')));
}

void main() {
  testWidgets('a closed card keeps the name on one line', (tester) async {
    expect((await _name(tester, isExpanded: false)).maxLines, 1);
  });

  testWidgets('an open card lets the name wrap to two lines', (tester) async {
    final name = await _name(tester, isExpanded: true);
    expect(name.maxLines, 2);
    expect(name.softWrap, isTrue);
  });
}

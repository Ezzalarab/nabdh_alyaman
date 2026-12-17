import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/domain/entities/event_card_data.dart';
import 'package:nabdh_alyaman/presentation/resources/theme_manager.dart';
import 'package:nabdh_alyaman/presentation/widgets/home/event_card.dart';

void main() {
  testWidgets('a long card fits a small screen with large text', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(320, 568);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);

    await tester.pumpWidget(
      MaterialApp(
        theme: getApplicationTheme(),
        builder: (context, child) => MediaQuery.withClampedTextScaling(
          minScaleFactor: 1.3,
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: EventCard(
              eventData: EventCardData(
                id: '1',
                title: 'دورة إسعافات أولية مجانية ' * 4,
                desc: 'وصف',
                image: '',
                date: '',
                place: 'صنعاء',
                link: '',
              ),
            ),
          ),
        ),
      ),
    );

    expect(tester.takeException(), isNull);
    // No link or phone: nothing to open.
    expect(find.text('لمعرفة المزيد'), findsNothing);
    expect(find.byIcon(Icons.access_time_outlined), findsNothing);
  });
}

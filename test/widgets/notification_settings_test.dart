import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/entities/notification_preferences.dart';
import 'package:nabdh_alyaman/domain/usecases/notifications_use_case.dart';
import 'package:nabdh_alyaman/presentation/cubit/notification_settings_cubit.dart';
import 'package:nabdh_alyaman/presentation/cubit/unread_count_cubit.dart';
import 'package:nabdh_alyaman/presentation/pages/notification_settings_page.dart';

import '../helpers/fake_notifications_repo.dart';

void main() {
  late FakeNotificationsRepository repo;
  late NotificationsUseCase useCase;

  setUp(() {
    repo = FakeNotificationsRepository();
    useCase = NotificationsUseCase(repository: repo);
  });

  test('preferences are read from the API shape', () {
    final p = NotificationPreferences.fromJson({
      'sosEnabled': false,
      'sosSnoozedUntil': '2026-12-20T10:00:00.000Z',
      'suggestReduce': true,
    });
    expect(p.sosEnabled, isFalse);
    expect(p.systemEnabled, isTrue);
    expect(p.sosSnoozedUntil, isNotNull);
    expect(p.suggestReduce, isTrue);
  });

  test(
    'the unread number keeps its value offline and resets on sign-out',
    () async {
      final cubit = UnreadCountCubit(useCase: useCase);
      repo.unread = 4;
      await cubit.refresh();
      repo.failure = OffLineFailure();
      await cubit.refresh();
      expect(cubit.state, 4);
      cubit.reset();
      expect(cubit.state, 0);
    },
  );

  Future<NotificationSettingsCubit> pumpView(WidgetTester tester) async {
    final cubit = NotificationSettingsCubit(useCase: useCase)..load();
    addTearDown(cubit.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Directionality(
          textDirection: TextDirection.rtl,
          child: BlocProvider.value(
            value: cubit,
            child: const NotificationSettingsView(),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
    return cubit;
  }

  testWidgets('mute comes first; there are no retired options', (tester) async {
    await pumpView(tester);

    expect(find.text('كتم طلبات الاستغاثة مؤقتاً'), findsOneWidget);
    expect(find.text('يوم'), findsOneWidget);
    expect(find.text('أسبوع'), findsOneWidget);
    expect(find.text('شهر'), findsOneWidget);
    for (final gone in ['العاجل فقط', 'ساعات الهدوء', 'المسافة القصوى']) {
      expect(find.text(gone), findsNothing);
    }
    expect(
      tester.getTopLeft(find.text('كتم طلبات الاستغاثة مؤقتاً')).dy,
      lessThan(tester.getTopLeft(find.text('طلبات الاستغاثة')).dy),
    );
  });

  testWidgets('each control sends only what it changes', (tester) async {
    await pumpView(tester);
    await tester.tap(find.text('شهر'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إشعارات التطبيق'));
    await tester.pumpAndSettle();
    expect(repo.updates, [
      {'sosSnoozeHours': 720},
      {'systemEnabled': false},
    ]);
  });

  testWidgets('a failed save keeps the screen and says why', (tester) async {
    final cubit = await pumpView(tester);
    repo.failure = OffLineFailure();
    await tester.tap(find.text('إشعارات التطبيق'));
    await tester.pumpAndSettle();
    expect(cubit.state.preferences, isNotNull);
    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.text('طلبات الاستغاثة'), findsOneWidget);
  });
}

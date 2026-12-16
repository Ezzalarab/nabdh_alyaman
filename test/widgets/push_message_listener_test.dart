import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/navigation/app_keys.dart';
import 'package:nabdh_alyaman/core/notifications/visible_screen.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/domain/usecases/notifications_use_case.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/cubit/unread_count_cubit.dart';
import 'package:nabdh_alyaman/presentation/listeners/push_message_listener.dart';

import '../helpers/fake_auth_repo.dart';
import '../helpers/fake_notifications_repo.dart';
import '../helpers/fake_preferences.dart';

RemoteMessage sos(String id, {String title = 'طلب دم · O+'}) => RemoteMessage(
  data: {
    'type': 'BLOOD_REQUEST',
    'requestId': id,
    'bloodType': 'O+',
    'urgency': 'HIGH',
  },
  notification: RemoteNotification(title: title, body: 'مستشفى الثورة'),
);

const system = RemoteMessage(
  data: {'type': 'ADMIN_BROADCAST'},
  notification: RemoteNotification(title: 'تحديث', body: 'جديد'),
);

void main() {
  late StreamController<RemoteMessage> foreground;
  late StreamController<RemoteMessage> opened;

  Future<void> pumpApp(WidgetTester tester) async {
    foreground = StreamController<RemoteMessage>();
    opened = StreamController<RemoteMessage>();
    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider(
            create: (_) => AuthBloc(
              authRepo: FakeAuthRepo(),
              sessionLifecycle: SessionLifecycle(),
              preferences: FakePreferences(),
            ),
          ),
          BlocProvider(
            create: (_) => UnreadCountCubit(
              useCase: NotificationsUseCase(
                repository: FakeNotificationsRepository(),
              ),
            ),
          ),
        ],
        child: PushMessageListener(
          foregroundMessages: foreground.stream,
          openedMessages: opened.stream,
          child: MaterialApp(
            navigatorKey: appNavigatorKey,
            home: const Scaffold(body: Text('home')),
          ),
        ),
      ),
    );
  }

  Future<void> push(WidgetTester tester, RemoteMessage message) async {
    foreground.add(message);
    await tester.pump();
    await tester.pump();
  }

  testWidgets('a foreground push shows a banner that leaves after 8 seconds', (
    tester,
  ) async {
    await pumpApp(tester);
    await push(tester, sos('7'));

    expect(find.text('طلب دم · O+'), findsOneWidget);
    expect(find.text('عرض'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);

    await tester.pump(const Duration(seconds: 9));
    expect(find.text('طلب دم · O+'), findsNothing);

    await tester.pumpWidget(const SizedBox());
    expect(foreground.hasListener, isFalse);
    expect(opened.hasListener, isFalse);
  });

  testWidgets('distress calls are summed up and not covered by app news', (
    tester,
  ) async {
    await pumpApp(tester);
    await push(tester, sos('1'));
    await push(tester, sos('2'));
    await push(tester, sos('3'));
    await push(tester, system);

    expect(find.text('3 طلبات دم جديدة'), findsOneWidget);
    expect(find.text('عرض'), findsOneWidget);
    expect(find.text('تحديث'), findsNothing);

    await tester.tap(find.byTooltip('إغلاق'));
    await tester.pump();
    expect(find.text('3 طلبات دم جديدة'), findsNothing);
  });

  testWidgets('no banner for the request already on screen', (tester) async {
    await pumpApp(tester);
    VisibleScreen.enterRequest('7');
    addTearDown(() => VisibleScreen.leaveRequest('7'));
    await push(tester, sos('7'));
    expect(find.text('عرض'), findsNothing);
  });
}

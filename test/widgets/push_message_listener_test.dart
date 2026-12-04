import 'dart:async';

import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/navigation/app_keys.dart';
import 'package:nabdh_alyaman/core/session/session_lifecycle.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/listeners/push_message_listener.dart';

import '../helpers/fake_auth_repo.dart';
import '../helpers/fake_preferences.dart';

void main() {
  testWidgets('a foreground push shows a SnackBar and stays on page (A8)', (
    tester,
  ) async {
    final foreground = StreamController<RemoteMessage>();
    final opened = StreamController<RemoteMessage>();
    final authBloc = AuthBloc(
      authRepo: FakeAuthRepo(),
      sessionLifecycle: SessionLifecycle(),
      preferences: FakePreferences(),
    );

    await tester.pumpWidget(
      BlocProvider.value(
        value: authBloc,
        child: PushMessageListener(
          foregroundMessages: foreground.stream,
          openedMessages: opened.stream,
          child: MaterialApp(
            navigatorKey: appNavigatorKey,
            scaffoldMessengerKey: appScaffoldMessengerKey,
            home: const Scaffold(body: Text('home')),
          ),
        ),
      ),
    );

    foreground.add(
      const RemoteMessage(
        data: {'type': 'BLOOD_REQUEST', 'requestId': '7'},
        notification: RemoteNotification(title: 'طلب دم', body: 'O+'),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('طلب دم\nO+'), findsOneWidget);
    expect(find.text('عرض'), findsOneWidget);
    expect(find.text('home'), findsOneWidget);

    await tester.pumpWidget(const SizedBox());
    expect(foreground.hasListener, isFalse);
    expect(opened.hasListener, isFalse);
  });
}

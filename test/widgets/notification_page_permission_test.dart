import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/constants/storage_keys.dart';
import 'package:nabdh_alyaman/core/notifications/fcm_service.dart';
import 'package:nabdh_alyaman/data/datasources/local/preferences_local_datasource.dart';
import 'package:nabdh_alyaman/di.dart' as di;
import 'package:nabdh_alyaman/domain/usecases/notifications_use_case.dart';
import 'package:nabdh_alyaman/presentation/blocs/notifications/notifications_bloc.dart';
import 'package:nabdh_alyaman/presentation/pages/notfication_page.dart';

import '../helpers/fake_notifications_repo.dart';
import '../helpers/fake_preferences.dart';

class _FakeFcm extends Fake implements FcmService {
  bool granted = false;
  int requests = 0;

  @override
  Future<bool> needsPermission() async => !granted;

  @override
  Future<void> requestPermission() async => requests++;
}

void main() {
  late _FakeFcm fcm;
  late FakePreferences prefs;
  late NotificationsBloc bloc;

  setUp(() {
    fcm = _FakeFcm();
    prefs = FakePreferences();
    final useCase = NotificationsUseCase(
      repository: FakeNotificationsRepository(),
    );
    bloc = NotificationsBloc(notificationsUseCase: useCase);
    di.gi.registerSingleton<FcmService>(fcm);
    di.gi.registerSingleton<PreferencesLocalDataSource>(prefs);
    di.gi.registerSingleton<NotificationsUseCase>(useCase);
  });

  tearDown(() async {
    await bloc.close();
    await di.gi.reset();
  });

  Future<void> open(WidgetTester tester) async {
    await tester.pumpWidget(
      MaterialApp(
        home: BlocProvider.value(value: bloc, child: const NotificationPage()),
      ),
    );
    await tester.pumpAndSettle();
  }

  testWidgets('the first visit asks the system once', (tester) async {
    await open(tester);
    expect(fcm.requests, 1);
    expect(prefs.flags, contains(StorageKeys.pushRequested));

    await open(tester);
    expect(fcm.requests, 1);
  });

  testWidgets('a user who was already asked is not asked again', (
    tester,
  ) async {
    prefs.flags.add(StorageKeys.pushRequested);
    await open(tester);
    expect(fcm.requests, 0);
  });

  testWidgets('granted permission is not requested and shows no warning', (
    tester,
  ) async {
    fcm.granted = true;
    await open(tester);
    expect(fcm.requests, 0);
    expect(find.text('الإشعارات موقوفة من إعدادات الهاتف'), findsNothing);
  });

  testWidgets('refused permission shows the strip above the list', (
    tester,
  ) async {
    prefs.flags.add(StorageKeys.pushRequested);
    await open(tester);
    expect(find.text('الإشعارات موقوفة من إعدادات الهاتف'), findsOneWidget);
  });
}

// End-to-end walk through the main screens against a LOCAL backend only:
// flutter test integration_test -d <simulator> \
//   --dart-define=API_BASE_URL=http://127.0.0.1:3999/api/v1 \
//   --dart-define=E2E_PASSWORD=<any test password>
// Accounts needed before the run: see PHONE_RESET below (a user whose
// password hash is NULL). Guest search limit should be set to 1.
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nabdh_alyaman/core/config/app_config.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/core/navigation/app_keys.dart';
import 'package:nabdh_alyaman/di.dart' as di;
import 'package:nabdh_alyaman/main.dart' as app;
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_event.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_state.dart';
import 'package:nabdh_alyaman/presentation/blocs/search/search_bloc.dart';
import 'package:nabdh_alyaman/presentation/pages/notfication_page.dart';
import 'package:nabdh_alyaman/presentation/pages/search_page.dart';
import 'package:nabdh_alyaman/presentation/pages/setting_page.dart';
import 'package:nabdh_alyaman/presentation/pages/sign_in_page.dart';
import 'package:nabdh_alyaman/presentation/pages/sign_up_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

const password = String.fromEnvironment('E2E_PASSWORD');
const phoneNew = '771000001';
const phoneReset = '771000009'; // PHONE_RESET

late WidgetTester t;
final results = <String>[];

Future<void> settle([int ms = 800]) async {
  for (var i = 0; i < ms ~/ 100; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
}

Future<void> waitFor(Finder f, {int seconds = 20}) async {
  for (var i = 0; i < seconds * 10; i++) {
    await t.pump(const Duration(milliseconds: 100));
    if (f.evaluate().isNotEmpty) return;
  }
  final seen = find
      .byType(Text)
      .evaluate()
      .map((e) => (e.widget as Text).data)
      .whereType<String>()
      .toSet()
      .join(' | ');
  fail('not found: $f\n on screen: $seen');
}

Future<void> tap(Finder f) async {
  await waitFor(f);
  await t.ensureVisible(f.first);
  await settle(300);
  await t.tap(f.first);
  await settle();
}

Future<void> type(String hint, String value) async {
  final field = find.widgetWithText(TextFormField, hint);
  await waitFor(field);
  await t.enterText(field.first, value);
  await settle(200);
}

/// Opens the dropdown showing [hint] and picks [item] (or the first one).
Future<void> pick(String hint, [String? item]) async {
  // The hint itself ignores pointers; tap the field that holds it.
  await tap(
    find.ancestor(
      of: find.text(hint),
      matching: find.byWidgetPredicate((w) => w is DropdownButtonFormField),
    ),
  );
  if (item != null) {
    // Blood types carry an invisible direction mark after the text.
    await tap(find.textContaining(item).hitTestable());
    return;
  }
  // Tap the label itself: the item box is wider than its hit area.
  final menu = find
      .descendant(
        of: find.byWidgetPredicate((w) => w is DropdownMenuItem),
        matching: find.byType(Text),
      )
      .hitTestable();
  await waitFor(menu);
  await t.tap(menu.first);
  await settle();
}

NavigatorState get nav => appNavigatorKey.currentState!;
AuthBloc get auth => nav.context.read<AuthBloc>();

Future<void> home() async {
  nav.popUntil((r) => r.isFirst);
  await settle(1500);
}

Future<void> step(String name, Future<void> Function() body) async {
  try {
    await body();
    final error = t.takeException();
    if (error != null) throw error;
    results.add('PASS $name');
  } catch (e) {
    t.takeException();
    results.add('FAIL $name :: $e');
  }
  debugPrint('E2E ${results.last}');
}

Future<void> dismissPushDialog() async {
  await settle(1500);
  final later = find.text('ليس الآن');
  if (later.evaluate().isNotEmpty) await tap(later);
}

Future<void> signOut() async {
  auth.add(AuthLogoutRequested());
  await settle(3000);
  await home();
}

Future<void> signIn(String phone, String pass) async {
  nav.pushNamed(SignInPage.routeName);
  await settle(1500);
  await type('البريد الإلكتروني أو رقم الهاتف', phone);
  await tap(find.text('متابعة'));
  await type('كلمة المرور', pass);
  await tap(find.text('دخول'));
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('main flows', (tester) async {
    t = tester;
    final host = Uri.parse(AppConfig.apiBaseUrl).host;
    expect(host, '127.0.0.1', reason: 'never run this against a real server');
    expect(password.length, greaterThan(7));

    await const FlutterSecureStorage().deleteAll();
    await (await SharedPreferences.getInstance()).clear();
    app.main();
    await settle(8000);

    await step('home opens for a guest with welcome card', () async {
      await waitFor(find.textContaining('مرحبًا بك في نبض اليمن'));
      await tap(find.byTooltip('إغلاق'));
      expect(find.textContaining('مرحبًا بك في نبض اليمن'), findsNothing);
    });

    await step('sign-up step 1 reaches the server', () async {
      nav.pushNamed(SignUpPage.routeName);
      await settle(1500);
      await type('رقم هاتفك للتواصل', phoneNew);
      await type('البريد الإلكتروني', 'e2e@example.com');
      await tap(find.text('التالي'));
      await waitFor(find.text('الجنس'));
    });

    await step('location dialog at sign-up', () async {
      await type('اسمك', 'متبرع تجربة');
      await pick('فصيلة دمك', 'O+');
      await pick('الجنس', 'ذكر');
      await tap(find.text('التالي'));
      await waitFor(find.textContaining('يُستحسن السماح'));
      await tap(find.text('سماح'));
      expect(find.textContaining('يُستحسن السماح'), findsNothing);
    });

    await step('sign-up creates the account', () async {
      await pick('المحافظة');
      await settle(2000);
      await pick('المديرية');
      await type('أنشئ كلمة مرور', password);
      await tap(find.text('إنشاء'));
      await settle(5000);
      expect(auth.state, isA<AuthAuthenticated>());
      await dismissPushDialog();
    });

    // The local server has no email service: the request fails, and the user
    // must stay signed in. The dialog itself is covered by a widget test.
    await step('email code request failing keeps the user signed in', () async {
      await home();
      nav.pushNamed(SettingPage.routeName);
      await settle(3000);
      await tap(find.text('إرسال رمز التحقق'));
      await settle(3000);
      expect(auth.state, isA<AuthAuthenticated>());
    });

    await step('notification settings and list', () async {
      await home();
      nav.pushNamed(SettingPage.routeName);
      await settle(2000);
      await tap(find.text('الإشعارات'));
      await waitFor(find.text('طلبات الاستغاثة'));
      await tap(find.text('العاجل فقط'));
      await settle(2000);
      await home();
      nav.pushNamed(NotificationPage.routeName);
      await settle(3000);
      expect(find.textContaining('لا يوجد إنترنت'), findsNothing);
    });

    await step('blood request (local server only)', () async {
      await home();
      nav.pushNamed(SearchPage.routeName);
      await settle(2000);
      await tap(find.text('استغاثة'));
      await tap(find.text('متابعة'));
      await pick('فصيلة الدم المطلوبة *', 'A+');
      await pick('المحافظة');
      await settle(2000);
      await pick('المديرية');
      await type('اسم المستشفى *', 'مستشفى التجربة');
      await type('عدد الوحدات المطلوبة *', '2');
      await tap(find.text('تحديد موقعي الحالي *'));
      await waitFor(find.textContaining('الموقع:'));
      await tap(find.text('إرسال طلب الاستغاثة'));
      await settle(5000);
      expect(find.text('إرسال طلب الاستغاثة'), findsNothing);
      expect(find.textContaining('مستشفى التجربة'), findsWidgets);
    });

    await step('sign out then sign in', () async {
      await signOut();
      expect(auth.state, isA<AuthUnauthenticated>());
      await signIn(phoneNew, password);
      await settle(4000);
      expect(auth.state, isA<AuthAuthenticated>());
      await dismissPushDialog();
      await signOut();
    });

    await step('forgot-password dialog for an account needing reset', () async {
      await signIn(phoneReset, password);
      await waitFor(find.text('تعيين كلمة مرور جديدة'));
      await tap(find.text('نسيت كلمة المرور').last);
      expect(find.text('تعيين كلمة مرور جديدة'), findsNothing);
    });

    await step('guest search limit', () async {
      await home();
      nav.pushNamed(SearchPage.routeName);
      await settle(2000);
      final search = nav.context.read<SearchBloc>();
      final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
      // Two donors in one district, so a limit of 1 hides something.
      final states = await di.gi<LocationsLoader>().loadStates();
      final stateId = states.first.stateId;
      final district = (await di.gi<LocationsLoader>().loadDistricts(
        stateId,
      )).first;
      for (final n in [2, 3]) {
        try {
          await dio.post<void>(
            '/auth/register',
            data: {
              'fullName': 'متبرع $n',
              'phone': '96777100000$n',
              'password': password,
              'bloodType': 'B+',
              'gender': 'MALE',
              'email': 'e2e$n@example.com',
              'stateId': stateId,
              'districtId': district.districtId,
              'locationId': district.districtId,
              // Without coordinates the server keeps a donor hidden.
              'lat': 15.3694,
              'lon': 44.1910,
            },
          );
        } on DioException catch (e) {
          debugPrint('seed $n: ${e.response?.data}');
        }
      }
      search.add(
        SearchRequested(
          bloodType: 'B+',
          stateId: stateId,
          districtIds: [district.districtId],
        ),
      );
      await settle(5000);
      await waitFor(find.text('تسجيل الدخول'));
      final seen = find
          .byType(Text)
          .evaluate()
          .map((e) => (e.widget as Text).data)
          .whereType<String>()
          .join(' | ');
      debugPrint('E2E guest screen: $seen');
    });

    debugPrint('E2E SUMMARY\n${results.join('\n')}');
    expect(results.where((r) => r.startsWith('FAIL')), isEmpty);
  }, timeout: const Timeout(Duration(minutes: 8)));
}

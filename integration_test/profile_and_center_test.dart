// Profile, photo, map, deletion and medical-center screens, LOCAL backend only:
// flutter test integration_test/profile_and_center_test.dart -d <simulator> \
//   --dart-define=API_BASE_URL=http://127.0.0.1:3999/api/v1 \
//   --dart-define=E2E_PASSWORD=<any test password>
// Needed before the run: the CENTER account PHONE_CENTER (centers are created
// by the administration, not in the app).
import 'dart:io';
import 'dart:ui' as ui;

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:nabdh_alyaman/core/config/app_config.dart';
import 'package:nabdh_alyaman/core/locations/locations_loader.dart';
import 'package:nabdh_alyaman/di.dart' as di;
import 'package:nabdh_alyaman/main.dart' as app;
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_state.dart';
import 'package:nabdh_alyaman/presentation/blocs/profile/profile_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/search/search_bloc.dart';
import 'package:nabdh_alyaman/presentation/pages/about_page.dart';
import 'package:nabdh_alyaman/presentation/pages/center/center_donation_page.dart';
import 'package:nabdh_alyaman/presentation/pages/center/center_stock_history_page.dart';
import 'package:nabdh_alyaman/presentation/pages/delete_account_page.dart';
import 'package:nabdh_alyaman/presentation/pages/edit_main_center_data.dart';
import 'package:nabdh_alyaman/presentation/pages/edit_main_data_page.dart';
import 'package:nabdh_alyaman/presentation/pages/profile_center.dart';
import 'package:nabdh_alyaman/presentation/pages/search_page.dart';
import 'package:nabdh_alyaman/presentation/pages/setting_page.dart';
import 'package:path_provider/path_provider.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'support/driver.dart';

const phoneDonor = '771000021';
const phoneCenter = '771000050'; // PHONE_CENTER

Future<File> testPhoto() async {
  final recorder = ui.PictureRecorder();
  Canvas(recorder).drawRect(
    const Rect.fromLTWH(0, 0, 600, 600),
    Paint()..color = const Color(0xFF2266AA),
  );
  final image = await recorder.endRecording().toImage(600, 600);
  final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
  final dir = await getTemporaryDirectory();
  return File('${dir.path}/e2e-photo.png')
    ..writeAsBytesSync(bytes!.buffer.asUint8List());
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'profile, photo, map, deletion and center',
    (tester) async {
      t = tester;
      expect(Uri.parse(AppConfig.apiBaseUrl).host, '127.0.0.1');
      expect(password.length, greaterThan(7));

      await const FlutterSecureStorage().deleteAll();
      await (await SharedPreferences.getInstance()).clear();
      app.main();
      await settle(8000);

      final states = await di.gi<LocationsLoader>().loadStates();
      final stateId = states.first.stateId;
      final district = (await di.gi<LocationsLoader>().loadDistricts(
        stateId,
      )).first;
      final dio = Dio(BaseOptions(baseUrl: AppConfig.apiBaseUrl));
      var donorId = 0;
      try {
        final res = await dio.post<Map<String, dynamic>>(
          '/auth/register',
          data: {
            'fullName': 'متبرع الملف',
            'phone': '967$phoneDonor',
            'password': password,
            'bloodType': 'AB+',
            'gender': 'MALE',
            'email': 'profile@example.com',
            'stateId': stateId,
            'districtId': district.districtId,
            'locationId': district.districtId,
            'lat': 15.3694,
            'lon': 44.1910,
          },
        );
        donorId = int.parse('${(res.data!['user'] as Map)['id']}');
      } on DioException catch (e) {
        debugPrint('seed: ${e.response?.data}');
      }

      await step('donor signs in', () async {
        await signIn(phoneDonor, password);
        await settle(4000);
        expect(auth.state, isA<AuthAuthenticated>());
        await dismissPushDialog();
      });

      await step('edit basic data', () async {
        await home();
        nav.push(
          MaterialPageRoute<void>(builder: (_) => const EditMainDataPage()),
        );
        await settle(4000);
        await t.enterText(find.byType(TextFormField).first, 'اسم معدل');
        await tap(find.text('حفظ'));
        await waitFor(find.textContaining('بنجاح'));
      });

      await step('visibility and GPS switches save', () async {
        await home();
        nav.pushNamed(SettingPage.routeName);
        await settle(4000);
        // Saved the moment it is flipped: there is no save button.
        expect(find.text('حفظ'), findsNothing);
        await tap(find.byType(Switch).first);
        await settle(2500);
        expect(find.byType(CircularProgressIndicator), findsNothing);
      });

      await step('profile photo upload', () async {
        await home();
        nav.pushNamed(SettingPage.routeName);
        await settle(4000);
        // ignore: use_build_context_synchronously
        final bloc = nav.context.read<ProfileBloc>();
        // The system picker cannot be driven; hand the bloc a file as it does.
        bloc.add(ProfileImageUploadRequested(await testPhoto()));
        await settle(8000);
        final state = bloc.state;
        expect(state, isNot(isA<ProfileFailure>()));
        bloc.add(ProfileLoadRequested());
        await settle(5000);
        expect((bloc.state as ProfileGetData).donors.image, isNotEmpty);
        // Open the page again so the stored photo is downloaded and decoded.
        nav.pop();
        nav.pushNamed(SettingPage.routeName);
        await settle(6000);
      });

      await step('map opens from search', () async {
        await home();
        nav.pushNamed(SearchPage.routeName);
        await settle(2000);
        // ignore: use_build_context_synchronously
        nav.context.read<SearchBloc>().add(
          SearchRequested(
            bloodType: 'AB+',
            stateId: stateId,
            districtIds: [district.districtId],
          ),
        );
        await settle(5000);
        await tap(find.byTooltip('الخريطة'));
        // A first-visit tip comes up before the map.
        if (find.text('فهمت').evaluate().isNotEmpty) {
          await tap(find.text('فهمت'));
        }
        await waitFor(find.text('الخريطة'));
        await settle(8000);
      });

      await step('about page', () async {
        await home();
        nav.pushNamed(AboutPage.routeName);
        await settle(3000);
      });

      await step('delete account', () async {
        await home();
        nav.push(
          MaterialPageRoute<void>(builder: (_) => const DeleteAccountPage()),
        );
        await settle(2000);
        await tap(find.text('حذف حسابي نهائيًا'));
        await tap(find.text('حذف نهائيًا'));
        await settle(5000);
        expect(auth.state, isA<AuthUnauthenticated>());
      });

      await step('center signs in', () async {
        await home();
        await signIn(phoneCenter, password);
        await settle(4000);
        expect(auth.state, isA<AuthAuthenticated>());
        await dismissPushDialog();
      });

      await step('center updates blood stock', () async {
        await home();
        nav.pushNamed(ProfileCenterPage.routeName);
        await settle(5000);
        await tap(find.byIcon(Icons.add));
        await tap(find.byIcon(Icons.add));
        await tap(find.text('حفظ'));
        await waitFor(find.text('سبب التعديل (اختياري)'));
        await tap(find.text('حفظ').last);
        await waitFor(find.textContaining('تم تحديث المخزون'));
      });

      await step('center stock history', () async {
        await home();
        nav.pushNamed(CenterStockHistoryPage.routeName);
        await settle(5000);
        expect(find.text('لا يوجد سجل حتى الآن'), findsNothing);
        await waitFor(find.textContaining('A+'));
      });

      await step('center records a donation', () async {
        // The first donor was deleted above; record one for a fresh donor.
        final res = await dio.post<Map<String, dynamic>>(
          '/auth/register',
          data: {
            'fullName': 'متبرع للمركز',
            'phone': '967771000022',
            'password': password,
            'bloodType': 'O+',
            'gender': 'MALE',
            'email': 'donation@example.com',
            'stateId': stateId,
            'districtId': district.districtId,
            'locationId': district.districtId,
          },
        );
        donorId = int.parse('${(res.data!['user'] as Map)['id']}');
        await home();
        nav.pushNamed(CenterDonationPage.routeName);
        await settle(3000);
        await type('معرّف المتبرع', '$donorId');
        await tap(find.text('تسجيل التبرع').hitTestable());
        await waitFor(find.textContaining('تم تسجيل التبرع'));
      });

      await step('center edits its data', () async {
        await home();
        nav.pushNamed(EditMainCenterDataPage.routeName);
        await settle(5000);
        await t.enterText(
          find.byType(TextFormField).first,
          'مركز التجربة المعدل',
        );
        await type('المنطقة', 'حي التجربة');
        await tap(find.text('حفظ'));
        await waitFor(find.textContaining('تم حفظ بيانات المركز'));
      });

      debugPrint('E2E SUMMARY\n${results.join('\n')}');
      expect(results.where((r) => r.startsWith('FAIL')), isEmpty);
    },
    timeout: const Timeout(Duration(minutes: 10)),
  );
}

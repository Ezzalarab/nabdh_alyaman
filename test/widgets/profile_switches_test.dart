import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/error/failures.dart';
import 'package:nabdh_alyaman/domain/entities/donor.dart';
import 'package:nabdh_alyaman/domain/usecases/profile_use_case.dart';
import 'package:nabdh_alyaman/presentation/blocs/profile/profile_bloc.dart';
import 'package:nabdh_alyaman/presentation/widgets/setting/profile_body.dart';

import '../blocs/profile_bloc_test.dart' show FakeProfileRepository;

void main() {
  late FakeProfileRepository repo;
  late ProfileBloc bloc;

  Future<void> pump(WidgetTester tester, Donor donor) async {
    repo = FakeProfileRepository()..donor = donor;
    bloc = ProfileBloc(profileUseCase: ProfileUseCase(profileRepository: repo));
    addTearDown(bloc.close);
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: BlocProvider.value(
            value: bloc,
            child: BlocBuilder<ProfileBloc, ProfileState>(
              builder: (context, state) => SingleChildScrollView(
                child: ProfileBody(
                  donor: state is ProfileGetData ? state.donors : donor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Donor donor({String shown = '1', String phone = '1', DateTime? autoShowAt}) =>
      Donor(
        id: '1',
        email: '',
        name: 'a',
        phone: '967771234567',
        bloodType: 'O+',
        state: '100',
        district: '1001',
        neighborhood: '',
        isShown: shown,
        isShownPhone: phone,
        autoShowAt: autoShowAt,
      );

  bool isOn(WidgetTester tester, String title) => tester
      .widget<SwitchListTile>(find.widgetWithText(SwitchListTile, title))
      .value;

  testWidgets('a switch is saved the moment it is flipped; no save button', (
    tester,
  ) async {
    await pump(tester, donor());
    expect(find.text('حفظ'), findsNothing);

    await tester.tap(find.text('إظهار رقم هاتفي للباحثين'));
    await tester.pumpAndSettle();

    expect(repo.settingsSent, [
      {'isPhoneShown': false},
    ]);
    expect(isOn(tester, 'إظهار رقم هاتفي للباحثين'), isFalse);
    expect(find.textContaining('لن يظهر رقمك في البحث'), findsOneWidget);
  });

  testWidgets('a failed save puts the switch back', (tester) async {
    await pump(tester, donor());
    repo.settingsFailure = OffLineFailure();

    await tester.tap(find.text('إظهار رقم هاتفي للباحثين'));
    await tester.pumpAndSettle();

    expect(isOn(tester, 'إظهار رقم هاتفي للباحثين'), isTrue);
  });

  testWidgets('hiding asks first and says when the donor comes back', (
    tester,
  ) async {
    await pump(tester, donor());

    await tester.tap(find.text('الظهور في قائمة المتبرعين'));
    await tester.pumpAndSettle();
    expect(find.text('إيقاف الظهور؟'), findsOneWidget);

    await tester.tap(find.text('إلغاء'));
    await tester.pumpAndSettle();
    expect(repo.settingsSent, isEmpty);

    await tester.tap(find.text('الظهور في قائمة المتبرعين'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('إيقاف الظهور'));
    await tester.pumpAndSettle();
    expect(repo.settingsSent, [
      {'isShown': false},
    ]);
  });

  testWidgets('the return date shows under a hidden donor, and the phone '
      'switch waits for visibility', (tester) async {
    await pump(tester, donor(shown: '0', autoShowAt: DateTime(2027, 6, 17)));

    expect(find.text('سيعود ظهورك تلقائياً في 2027-06-17'), findsOneWidget);
    expect(
      tester
          .widget<SwitchListTile>(
            find.widgetWithText(SwitchListTile, 'إظهار رقم هاتفي للباحثين'),
          )
          .onChanged,
      isNull,
    );
  });
}

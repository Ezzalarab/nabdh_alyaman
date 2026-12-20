import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/data/data_sources/local_data.dart';
import 'package:nabdh_alyaman/presentation/blocs/app_config/app_config_bloc.dart';
import 'package:nabdh_alyaman/presentation/widgets/forms/google_sign_in_button.dart';

class _Config extends Fake implements AppConfigBloc {
  _Config(bool enabled) {
    data.googleSignInEnabled = enabled;
  }

  @override
  final data = LocalData.initialAppData;

  @override
  AppConfigState get state => AppConfigInitial();

  @override
  Stream<AppConfigState> get stream => const Stream.empty();

  @override
  Future<void> close() async {}
}

Future<void> _pump(WidgetTester tester, {required bool enabled}) async {
  final was = LocalData.initialAppData.googleSignInEnabled;
  addTearDown(() => LocalData.initialAppData.googleSignInEnabled = was);
  await tester.pumpWidget(
    BlocProvider<AppConfigBloc>(
      create: (_) => _Config(enabled),
      child: const MaterialApp(
        home: Scaffold(body: GoogleSignInButton(supported: true)),
      ),
    ),
  );
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('shows the button with its logo and the «أو» divider', (
    tester,
  ) async {
    await _pump(tester, enabled: true);
    expect(find.byKey(const Key('google_sign_in')), findsOneWidget);
    expect(find.byType(SvgPicture), findsOneWidget);
    expect(find.text('أو'), findsOneWidget);
  });

  testWidgets('leaves nothing behind while the flag is off', (tester) async {
    await _pump(tester, enabled: false);
    expect(find.byKey(const Key('google_sign_in')), findsNothing);
    expect(find.text('أو'), findsNothing);
  });
}

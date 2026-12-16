// Small helpers shared by the end-to-end walks.
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nabdh_alyaman/core/navigation/app_keys.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_bloc.dart';
import 'package:nabdh_alyaman/presentation/blocs/auth/auth_event.dart';
import 'package:nabdh_alyaman/presentation/pages/sign_in_page.dart';

const password = String.fromEnvironment('E2E_PASSWORD');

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

import 'package:app/app/app.dart';
import 'package:app/core/time/vienna_time.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';

/// What main() does before runApp. Call in setUpAll of widget tests that pump the whole app.
Future<void> initAppForTests() async {
  ViennaTime.init();
  await initializeDateFormatting('de_AT');
}

/// The whole app on a phone-sized screen (so the bottom navigation has room), settled.
Future<void> pumpApp(WidgetTester tester, List<Override> overrides) async {
  tester.view.physicalSize = const Size(1170, 2532);
  tester.view.devicePixelRatio = 3;
  addTearDown(tester.view.reset);
  // No automatic retries of failed providers: their timers would keep pumpAndSettle busy and
  // hide error states.
  await tester.pumpWidget(ProviderScope(overrides: overrides, retry: (_, _) => null, child: const BcubeApp()));
  await tester.pumpAndSettle();
}

/// Taps the button with this label (buttons expose their label as semantics).
Future<void> tapButton(WidgetTester tester, String label) async {
  final finder = find.bySemanticsLabel(label).last;
  await tester.ensureVisible(finder);
  await tester.pumpAndSettle(); // lay out the new scroll position before tapping
  await tester.tap(finder);
  await tester.pumpAndSettle();
}

/// Guests start on the cubes (as on the web); this opens the login like a guest would:
/// Einstellungen -> Anmelden.
Future<void> openLogin(WidgetTester tester) async {
  await tester.tap(find.text('Einstellungen').last);
  await tester.pumpAndSettle();
  await tapButton(tester, 'Anmelden');
}

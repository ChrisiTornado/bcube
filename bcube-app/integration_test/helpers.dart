// Helpers for the on-device tests (real app, real dev stack). See integration_test/README.md.
import 'package:app/app/app.dart';
import 'package:app/core/config/api_base_url.dart';
import 'package:app/core/time/vienna_time.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Call first in main() of every device test.
void setUpDeviceTests() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(() async {
    ViennaTime.init();
    await initializeDateFormatting('de_AT');
  });
}

/// Starts the app as main() does. Calling it again simulates a relaunch: new providers,
/// the session must come back from secure storage.
Future<void> launch(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  final prefs = await SharedPreferences.getInstance();
  await tester.pumpWidget(
    ProviderScope(overrides: [sharedPreferencesProvider.overrideWithValue(prefs)], child: const BcubeApp()),
  );
}

/// Pumps until [finder] shows up. Real network calls do not let pumpAndSettle settle reliably.
Future<void> waitFor(WidgetTester tester, Finder finder, {Duration timeout = const Duration(seconds: 20)}) async {
  final end = DateTime.now().add(timeout);
  while (DateTime.now().isBefore(end)) {
    await tester.pump(const Duration(milliseconds: 100));
    if (finder.evaluate().isNotEmpty) {
      // Let a running page transition finish so taps land where the widget ends up.
      await tester.pump(const Duration(milliseconds: 500));
      return;
    }
  }
  throw TestFailure('Timed out waiting for $finder. On screen: ${screenText()}');
}

/// Waits until one of [finders] shows up and returns its index.
Future<int> waitForAny(WidgetTester tester, List<Finder> finders) async {
  await waitFor(tester, find.byWidgetPredicate((_) => finders.any((finder) => finder.evaluate().isNotEmpty)));
  return finders.indexWhere((finder) => finder.evaluate().isNotEmpty);
}

String screenText() =>
    find.byType(RichText).evaluate().map((e) => (e.widget as RichText).text.toPlainText()).join(' | ');

/// Scrolls the current screen's list (lazily built) until [finder] is built and visible.
Future<void> scrollTo(WidgetTester tester, Finder finder) async {
  await tester.dragUntilVisible(finder, find.byType(ListView).last, const Offset(0, -300));
  await tester.pump(const Duration(milliseconds: 300));
}

Future<void> tap(WidgetTester tester, Finder finder) async {
  await tester.ensureVisible(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 400));
}

/// Focus first, as a person would: on a device the keyboard connection attaches asynchronously,
/// and enterText into a field that just lost focus (e.g. after a submit) would otherwise be lost.
Future<void> type(WidgetTester tester, Finder finder, String text) async {
  await tester.ensureVisible(finder);
  await tester.tap(finder);
  await tester.pump(const Duration(milliseconds: 300));
  await tester.enterText(finder, text);
  await tester.pump();
}

Finder field(String label) => find.widgetWithText(TextFormField, label);
Finder button(String label) => find.bySemanticsLabel(label).last;
Finder tab(String label) => find.widgetWithText(NavigationDestination, label);
final loginScreen = find.text('Melde dich mit deinem bcube-Konto an.');
final userShell = find.text('Cubes');

/// The settings tab of a guest.
final guestSettings = find.text('Nicht angemeldet');

const testPassword = 'Testpass123';

/// Registers a fresh `native-<timestamp>@bcube.test` account (with its own phone number, so it
/// gets the welcome voucher) through the app; ends on the Cubes tab. Returns the email.
Future<String> registerFreshAccount(WidgetTester tester) async {
  final stamp = DateTime.now().millisecondsSinceEpoch;
  final email = 'native-$stamp@bcube.test';
  // A new number per account: the backend grants the welcome voucher once per phone number.
  final phone = '+43 660 ${(stamp % 10000000).toString().padLeft(7, '0')}';
  await tap(tester, button('Registrieren'));
  await waitFor(tester, find.text('Erstelle dein bcube-Konto.'));
  await type(tester, field('Vorname'), 'Nina');
  await type(tester, field('Nachname'), 'Native');
  await type(tester, field('E-Mail'), email);
  await type(tester, field('Telefonnummer'), phone);
  await type(tester, field('Passwort'), testPassword);
  await tap(tester, find.byType(Checkbox));
  await tap(tester, button('Konto erstellen'));
  await waitFor(tester, find.textContaining('willkommen'));
  await waitFor(tester, userShell);
  // Signing up returns to where the login was opened (e.g. Einstellungen): start on the cubes.
  await tap(tester, tab('Cubes'));
  return email;
}

/// Signs out from the settings tab if signed in (guests start on the cubes); ends on the login
/// screen.
Future<void> ensureSignedOut(WidgetTester tester) async {
  final index = await waitForAny(tester, [loginScreen, userShell]);
  if (index == 0) return;
  await tap(tester, tab('Einstellungen'));
  final signedIn = await waitForAny(tester, [find.bySemanticsLabel('Abmelden'), guestSettings]) == 0;
  if (signedIn) {
    await tap(tester, button('Abmelden'));
  } else {
    await tap(tester, button('Anmelden'));
  }
  await waitFor(tester, loginScreen);
}

/// Every bottom-navigation label is a single line. Only meaningful on a device: widget tests
/// use a test font with square glyphs.
void expectTabLabelsOnOneLine() {
  final labels = find.descendant(of: find.byType(NavigationBar), matching: find.byType(RichText));
  expect(labels, findsWidgets);
  for (final element in labels.evaluate()) {
    final paragraph = element.renderObject! as RenderParagraph;
    final text = paragraph.text.toPlainText();
    final lineTops = paragraph
        .getBoxesForSelection(TextSelection(baseOffset: 0, extentOffset: text.length))
        .map((box) => box.top.round())
        .toSet();
    expect(lineTops, hasLength(1), reason: 'tab label "$text" wraps');
  }
}

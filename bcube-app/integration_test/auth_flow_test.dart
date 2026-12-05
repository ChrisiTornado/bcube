// Runs the real app on a simulator, emulator or phone against a running dev stack (no mocks):
// real HTTP, Keychain/Keystore, navigation. See integration_test/README.md.
import 'package:app/app/app.dart';
import 'package:app/core/config/api_base_url.dart';
import 'package:app/core/time/vienna_time.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  setUpAll(() async {
    ViennaTime.init();
    await initializeDateFormatting('de_AT');
  });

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
    final onScreen = find.byType(RichText).evaluate().map((e) => (e.widget as RichText).text.toPlainText());
    throw TestFailure('Timed out waiting for $finder. On screen: ${onScreen.join(' | ')}');
  }

  Future<void> tap(WidgetTester tester, Finder finder) async {
    await tester.ensureVisible(finder);
    await tester.pump();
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

  testWidgets('register, relaunch, logout, wrong password, login, reset error', (tester) async {
    final email = 'native-${DateTime.now().millisecondsSinceEpoch}@bcube.test';
    const password = 'Testpass123';

    await launch(tester);
    await waitFor(tester, loginScreen);

    // Register a new account.
    await tap(tester, button('Registrieren'));
    await waitFor(tester, find.text('Erstelle dein bcube-Konto.'));
    await type(tester, field('Vorname'), 'Nina');
    await type(tester, field('Nachname'), 'Native');
    await type(tester, field('E-Mail'), email);
    await type(tester, field('Telefonnummer'), '+43 660 1234567');
    await type(tester, field('Passwort'), password);
    await tap(tester, find.byType(Checkbox));
    await tap(tester, button('Konto erstellen'));
    await waitFor(tester, find.textContaining('willkommen'));
    await waitFor(tester, userShell);

    // Relaunch: the session comes back from secure storage, no login screen.
    await launch(tester);
    await waitFor(tester, userShell);
    expect(loginScreen, findsNothing);

    // Logout.
    await tap(tester, tab('Einstellungen'));
    await waitFor(tester, find.text(email));
    await tap(tester, button('Abmelden'));
    await waitFor(tester, loginScreen);

    // Wrong password: the backend message, still on login.
    await type(tester, field('E-Mail'), email);
    await type(tester, field('Passwort'), 'falsch-falsch');
    await tap(tester, button('Anmelden'));
    await waitFor(tester, find.textContaining('falsch'));
    expect(loginScreen, findsOneWidget);

    // Right password.
    await type(tester, field('Passwort'), password);
    await tap(tester, button('Anmelden'));
    await waitFor(tester, userShell);

    // Logout again; after a relaunch the login screen stays.
    await tap(tester, tab('Einstellungen'));
    await tap(tester, button('Abmelden'));
    await waitFor(tester, loginScreen);
    await launch(tester);
    await waitFor(tester, loginScreen);

    // Password reset step 1. A dev stack without mail credentials answers 500; either way the
    // app must show something and must not crash.
    await tap(tester, find.text('Passwort vergessen?'));
    await waitFor(tester, find.text('Passwort zurücksetzen'));
    await type(tester, field('E-Mail'), email);
    await tap(tester, button('Code senden'));
    final codeStep = find.text('Code eingeben');
    final error = find.text('Ein unerwarteter Fehler ist aufgetreten');
    await waitFor(tester, find.byWidgetPredicate((_) => codeStep.evaluate().isNotEmpty || error.evaluate().isNotEmpty));
    debugPrint(
      'reset step 1: ${codeStep.evaluate().isNotEmpty ? 'code sent' : 'backend error shown (no mail locally)'}',
    );
  });
}

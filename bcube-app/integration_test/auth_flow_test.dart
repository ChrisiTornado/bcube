// Runs the real app on a simulator, emulator or phone against a running dev stack (no mocks):
// real HTTP, Keychain/Keystore, navigation. See integration_test/README.md.
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'helpers.dart';

void main() {
  setUpDeviceTests();

  testWidgets('register, relaunch, logout, wrong password, login, guest after relaunch, reset error', (tester) async {
    await launch(tester);
    await ensureSignedOut(tester);
    final email = await registerFreshAccount(tester);

    expectTabLabelsOnOneLine();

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
    await type(tester, field('Passwort'), testPassword);
    await tap(tester, button('Anmelden'));
    await waitFor(tester, userShell);

    // Logout again; after a relaunch the app opens signed out, on the cubes (as a guest).
    await tap(tester, tab('Einstellungen'));
    await tap(tester, button('Abmelden'));
    await waitFor(tester, loginScreen);
    await launch(tester);
    await waitFor(tester, userShell);
    expect(loginScreen, findsNothing);
    await tap(tester, tab('Einstellungen'));
    await waitFor(tester, guestSettings);
    await tap(tester, button('Anmelden'));
    await waitFor(tester, loginScreen);

    // Password reset step 1. A dev stack without mail credentials answers 500; either way the
    // app must show something and must not crash.
    await tap(tester, find.text('Passwort vergessen?'));
    await waitFor(tester, find.text('Passwort zurücksetzen'));
    await type(tester, field('E-Mail'), email);
    await tap(tester, button('Code senden'));
    final step = await waitForAny(tester, [
      find.text('Code eingeben'),
      find.text('Ein unerwarteter Fehler ist aufgetreten'),
    ]);
    debugPrint('reset step 1: ${step == 0 ? 'code sent' : 'backend error shown (no mail locally)'}');
  });
}

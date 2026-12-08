import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

void main() {
  setUpAll(initAppForTests);

  testWidgets('signed out -> login; login as user -> user tabs; logout -> login', (tester) async {
    final auth = MockAuthRepository();
    when(
      () => auth.login(email: 'max@bcube.at', password: 'geheim'),
    ).thenAnswer((_) async => (session: const Session(token: 't', user: testUser), message: 'Willkommen zurück Max!'));

    await pumpApp(tester, await testOverrides(storage: InMemorySessionStorage(), auth: auth));
    // Guests start on the cubes, like on the web.
    expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsNothing);
    expect(find.text('Cubes'), findsWidgets);
    await openLogin(tester);
    expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);

    // Validation runs before any request.
    await tester.tap(find.bySemanticsLabel('Anmelden').last);
    await tester.pumpAndSettle();
    expect(find.text('Bitte gib eine gültige E-Mail-Adresse ein.'), findsOneWidget);
    verifyNever(
      () => auth.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    );

    await tester.enterText(find.byType(TextFormField).at(0), 'max@bcube.at');
    await tester.enterText(find.byType(TextFormField).at(1), 'geheim');
    await tester.tap(find.bySemanticsLabel('Anmelden').last);
    await tester.pumpAndSettle();

    for (final label in ['Cubes', 'Karte', 'Buchungen', 'Kalender', 'Einstellungen']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('Studios'), findsNothing, reason: 'no admin tabs');
    // After signing in always the cubes; the account is in the settings.
    expect(find.text('Max Muster'), findsNothing);
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
    expect(find.text('Max Muster'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Abmelden'), 200, scrollable: find.byType(Scrollable).last);
    await tapButton(tester, 'Abmelden');
    // Signing out ends every session of the account: confirmed first.
    expect(find.text('Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.'), findsOneWidget);
    await tester.tap(find.text('Abmelden').last);
    await tester.pumpAndSettle();
    expect(find.text('Erfolgreich abgemeldet.'), findsOneWidget);
    expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);
  });

  testWidgets('login error shows the backend message', (tester) async {
    final auth = MockAuthRepository();
    when(
      () => auth.login(
        email: any(named: 'email'),
        password: any(named: 'password'),
      ),
    ).thenThrow(
      const ApiException(ApiErrorKind.unauthorized, serverMessage: 'E-Mail oder Passwort ist falsch.', statusCode: 401),
    );

    await pumpApp(tester, await testOverrides(storage: InMemorySessionStorage(), auth: auth));
    await openLogin(tester);
    await tester.enterText(find.byType(TextFormField).at(0), 'max@bcube.at');
    await tester.enterText(find.byType(TextFormField).at(1), 'falsch');
    await tester.tap(find.bySemanticsLabel('Anmelden').last);
    await tester.pumpAndSettle();

    expect(find.text('E-Mail oder Passwort ist falsch.'), findsOneWidget);
  });

  testWidgets('stored admin session -> admin tabs', (tester) async {
    final users = MockUserRepository();
    when(() => users.getUser(2, token: 'admin-token')).thenAnswer((_) async => testAdmin);

    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 'admin-token', user: testAdmin)),
        users: users,
      ),
    );

    for (final label in ['Studios', 'Nutzer', 'Buchungen', 'Kalender', 'Einstellungen']) {
      expect(find.text(label), findsWidgets, reason: label);
    }
    expect(find.text('Karte'), findsNothing);
  });
}

import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  setUpAll(() {
    initAppForTests();
    registerFallbackValue(testUser);
  });

  late MockUserRepository users;
  late MockAuthRepository auth;
  late InMemorySessionStorage storage;

  Future<void> openSettings(WidgetTester tester, {User user = testUser}) async {
    users = MockUserRepository();
    auth = MockAuthRepository();
    storage = InMemorySessionStorage(Session(token: 't', user: user));
    when(() => users.getUser(user.id, token: 't')).thenAnswer((_) async => user);
    await pumpApp(tester, await testOverrides(storage: storage, users: users, auth: auth));
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
  }

  Future<void> openProfile(WidgetTester tester, {User user = testUser}) async {
    await openSettings(tester, user: user);
    await tester.tap(find.text('Persönliche Daten'));
    await tester.pumpAndSettle();
  }

  Finder settingsList() => find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first;

  void answerUpdate(User Function(Invocation) answer) => when(
    () => users.updateOwnProfile(
      user: any(named: 'user'),
      firstName: any(named: 'firstName'),
      lastName: any(named: 'lastName'),
      phone: any(named: 'phone'),
      street: any(named: 'street'),
      plz: any(named: 'plz'),
      city: any(named: 'city'),
      country: any(named: 'country'),
      email: any(named: 'email'),
    ),
  ).thenAnswer((invocation) async => answer(invocation));

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  testWidgets('edit name and phone: saved, settings show the new name', (tester) async {
    await openProfile(tester);
    answerUpdate((call) => testUser.copyWith(firstName: call.namedArguments[#firstName] as String));

    await tester.enterText(field('Vorname'), 'Erika');
    await tapButton(tester, 'Speichern');
    expect(find.text('Profil gespeichert.'), findsOneWidget);
    expect(find.textContaining('Erika'), findsWidgets, reason: 'back in the settings');
  });

  testWidgets('invalid email is caught before sending', (tester) async {
    await openProfile(tester);
    await tester.enterText(field('E-Mail'), 'kein-at');
    await tapButton(tester, 'Speichern');
    verifyNever(
      () => users.updateOwnProfile(
        user: any(named: 'user'),
        firstName: any(named: 'firstName'),
        lastName: any(named: 'lastName'),
        phone: any(named: 'phone'),
        street: any(named: 'street'),
        plz: any(named: 'plz'),
        city: any(named: 'city'),
        country: any(named: 'country'),
        email: any(named: 'email'),
      ),
    );
  });

  testWidgets('email changed: the old one stays until the code for the new one is entered', (tester) async {
    await openProfile(tester);
    answerUpdate((_) => testUser.copyWith(pendingEmail: 'neu@example.com'));

    await tester.enterText(field('E-Mail'), 'neu@example.com');
    await tapButton(tester, 'Speichern');
    expect(find.text('Neue E-Mail-Adresse bestätigen'), findsWidgets);
    final session = await storage.read();
    expect(session?.user.email, testUser.email, reason: 'still signed in with the old address');
    expect(session?.user.pendingEmail, 'neu@example.com');

    when(() => users.cancelEmailChange()).thenAnswer((_) async => testUser);
    await tapButton(tester, 'Abbrechen');
    expect((await storage.read())?.user.pendingEmail, isNull);
    expect(find.text('Neue E-Mail-Adresse bestätigen'), findsNothing);
  });

  testWidgets('address: its own screen; saved with the personal data unchanged', (tester) async {
    await openSettings(tester);
    expect(find.text('Hauptstraße 1, 1100 Wien'), findsOneWidget);
    answerUpdate((call) => testUser.copyWith(street: call.namedArguments[#street] as String));
    await tester.tap(find.text('Adresse'));
    await tester.pumpAndSettle();
    expect(find.widgetWithText(TextFormField, 'Vorname'), findsNothing);

    await tester.enterText(field('Straße und Hausnummer'), '');
    await tapButton(tester, 'Speichern');
    expect(find.text('Straße und Hausnummer sind erforderlich.'), findsOneWidget);

    await tester.enterText(field('Straße und Hausnummer'), 'Neugasse 9');
    await tapButton(tester, 'Speichern');
    verify(
      () => users.updateOwnProfile(
        user: any(named: 'user'),
        firstName: 'Max',
        lastName: 'Muster',
        phone: '+43 660 1234567',
        street: 'Neugasse 9',
        plz: '1100',
        city: 'Wien',
        country: 'Österreich',
        email: 'max@bcube.at',
      ),
    ).called(1);
    expect(find.text('Neugasse 9, 1100 Wien'), findsOneWidget, reason: 'back in the settings');
  });

  testWidgets('Google account: name and email locked, phone editable', (tester) async {
    await openProfile(tester, user: testUser.copyWith(authProvider: 'GOOGLE'));
    expect(find.textContaining('Google-Konto'), findsOneWidget);
    expect(tester.widget<TextFormField>(field('Vorname')).enabled, isFalse);
    expect(tester.widget<TextFormField>(field('E-Mail')).enabled, isFalse);
    expect(tester.widget<TextFormField>(field('Telefonnummer')).enabled, isTrue);
  });

  testWidgets('delete with open bookings: backend reason, still signed in', (tester) async {
    await openSettings(tester);
    when(() => users.deleteOwnAccount())
        .thenThrow(const ApiException(ApiErrorKind.conflict, serverMessage: 'Es gibt noch offene Buchungen'));

    await tester.scrollUntilVisible(find.text('Konto löschen'), 200, scrollable: settingsList());
    await tapButton(tester, 'Konto löschen');
    await tester.tap(find.text('Endgültig löschen'));
    await tester.pumpAndSettle();
    expect(find.text('Es gibt noch offene Buchungen'), findsOneWidget);
    expect(await storage.read(), isNotNull);
  });

  testWidgets('delete confirmed: account gone, signed out; cancel keeps it', (tester) async {
    await openSettings(tester);
    when(() => users.deleteOwnAccount()).thenAnswer((_) async {});
    await tester.scrollUntilVisible(find.text('Konto löschen'), 200, scrollable: settingsList());

    await tapButton(tester, 'Konto löschen');
    await tester.tap(find.text('Abbrechen'));
    await tester.pumpAndSettle();
    verifyNever(() => users.deleteOwnAccount());

    await tapButton(tester, 'Konto löschen');
    await tester.tap(find.text('Endgültig löschen'));
    await tester.pumpAndSettle();
    verify(() => users.deleteOwnAccount()).called(1);
    expect(find.text('Dein Konto wurde gelöscht.'), findsOneWidget);
    expect(await storage.read(), isNull);
  });

  testWidgets('change password: code to the own email, new password, still signed in', (tester) async {
    await openSettings(tester);
    when(() => auth.requestPasswordReset('max@bcube.at')).thenAnswer((_) async => 'Code erfolgreich gesendet');
    when(() => auth.verifyResetCode(email: 'max@bcube.at', code: '123456')).thenAnswer((_) async => 'reset-token');
    when(() => auth.changePassword(email: 'max@bcube.at', resetToken: 'reset-token', password: 'neu-und-lang'))
        .thenAnswer((_) async => 'Neues Passwort gespeichert');
    when(() => auth.login(email: 'max@bcube.at', password: 'neu-und-lang')).thenAnswer(
      (_) async =>
          (session: const Session(token: 't2', refreshToken: 'r2', user: testUser), message: 'Login erfolgreich'),
    );

    await tester.tap(find.text('Passwort ändern'));
    await tester.pumpAndSettle();
    expect(find.textContaining('an max@bcube.at'), findsOneWidget);

    await tapButton(tester, 'Code senden');
    await tester.enterText(find.byType(TextField).last, '123 456');
    await tester.pumpAndSettle();
    await tester.enterText(field('Neues Passwort'), 'neu-und-lang');
    await tester.enterText(field('Passwort wiederholen'), 'neu-und-lang');
    await tapButton(tester, 'Passwort speichern');

    expect(find.text('Neues Passwort gespeichert'), findsOneWidget);
    expect(find.text('Persönliche Daten'), findsOneWidget, reason: 'back in the settings');
    final session = await storage.read();
    expect(session?.refreshToken, 'r2', reason: 'signed in again: the new password ended the old session');
  });

  testWidgets('Google accounts have no password to change', (tester) async {
    await openSettings(tester, user: testUser.copyWith(authProvider: 'GOOGLE'));
    expect(find.text('Passwort ändern'), findsNothing);
  });
}

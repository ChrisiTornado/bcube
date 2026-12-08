import 'package:app/app/routes.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/models/user.dart';
import 'package:app/features/auth/data/google_sign_in.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

class _MockGoogleSignIn extends Mock implements GoogleSignIn {}

void main() {
  setUpAll(() async {
    await initAppForTests();
    registerFallbackValue(testUser);
  });

  late MockAuthRepository auth;
  late MockUserRepository users;
  late _MockGoogleSignIn google;
  late InMemorySessionStorage storage;

  setUp(() {
    auth = MockAuthRepository();
    users = MockUserRepository();
    google = _MockGoogleSignIn();
    storage = InMemorySessionStorage();
  });

  Future<List<Override>> overrides() async => [
    ...await testOverrides(storage: storage, auth: auth, users: users),
    googleSignInProvider.overrideWithValue(google),
  ];

  Finder field(String label) => find.widgetWithText(TextFormField, label);

  group('register', () {
    testWidgets('requires the terms and the age; only the mailed code signs in', (tester) async {
      when(
        () => auth.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
          street: any(named: 'street'),
          plz: any(named: 'plz'),
          city: any(named: 'city'),
          country: any(named: 'country'),
          acceptTerms: any(named: 'acceptTerms'),
          confirmAdult: any(named: 'confirmAdult'),
        ),
      ).thenAnswer((_) async => (email: 'max@bcube.at', message: 'Wir haben dir einen Code geschickt.'));
      when(() => auth.verifyEmail(email: 'max@bcube.at', code: '123456')).thenAnswer(
        (_) async => (session: const Session(token: 't', user: testUser), message: 'Registrierung erfolgreich!'),
      );

      await pumpApp(tester, await overrides());
      await openLogin(tester);
      await tapButton(tester, 'Registrieren');

      await tester.enterText(field('Vorname'), 'Max');
      await tester.enterText(field('Nachname'), 'Muster');
      await tester.enterText(field('E-Mail'), 'max@bcube.at');
      await tester.enterText(field('Telefonnummer'), '+43 660 1234567');
      await tester.enterText(field('Passwort'), 'kurz');
      await tapButton(tester, 'Konto erstellen');

      expect(find.text('Straße und Hausnummer sind erforderlich.'), findsOneWidget);
      await tester.enterText(field('Straße und Hausnummer'), 'Hauptstraße 1');
      await tester.enterText(field('PLZ'), '1100');
      await tester.enterText(field('Ort'), 'Wien');
      await tapButton(tester, 'Konto erstellen');

      expect(find.text('Das Passwort muss mindestens 8 Zeichen lang sein.'), findsOneWidget);
      expect(find.text('Bitte stimme den AGB und der Datenschutzerklärung zu.'), findsOneWidget);
      expect(find.text('Bitte bestätige, dass du mindestens 18 Jahre alt bist.'), findsOneWidget);
      verifyNever(
        () => auth.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
          street: any(named: 'street'),
          plz: any(named: 'plz'),
          city: any(named: 'city'),
          country: any(named: 'country'),
          acceptTerms: any(named: 'acceptTerms'),
          confirmAdult: any(named: 'confirmAdult'),
        ),
      );

      await tester.enterText(field('Passwort'), 'lang-genug');
      await tester.tap(find.byType(Checkbox).first);
      await tapButton(tester, 'Konto erstellen');
      // Still the age missing.
      expect(find.text('Bitte bestätige, dass du mindestens 18 Jahre alt bist.'), findsOneWidget);
      await tester.ensureVisible(find.byType(Checkbox).last);
      await tester.tap(find.byType(Checkbox).last);
      await tapButton(tester, 'Konto erstellen');

      verify(
        () => auth.register(
          email: 'max@bcube.at',
          password: 'lang-genug',
          firstName: 'Max',
          lastName: 'Muster',
          phone: '+43 660 1234567',
          street: 'Hauptstraße 1',
          plz: '1100',
          city: 'Wien',
          country: 'Österreich',
          acceptTerms: true,
          confirmAdult: true,
        ),
      ).called(1);
      // No session yet: the code screen, without a way around it.
      expect(storage.session, isNull);
      expect(find.text('E-Mail-Adresse bestätigen'), findsWidgets);
      expect(find.text('Später'), findsNothing);
      expect(find.textContaining('max@bcube.at'), findsWidgets);

      await tester.enterText(find.byType(TextField).first, '123456');
      await tester.pumpAndSettle();
      verify(() => auth.verifyEmail(email: 'max@bcube.at', code: '123456')).called(1);
      expect(find.text('Registrierung erfolgreich!'), findsOneWidget);
      expect(find.text('Cubes'), findsWidgets);
      expect(storage.session?.token, 't');
    });
  });

  testWidgets('login to an unconfirmed account leads to the code, without a session', (tester) async {
    when(() => auth.login(email: 'max@bcube.at', password: 'lang-genug')).thenThrow(
      const ApiException(
        ApiErrorKind.forbidden,
        statusCode: 403,
        serverMessage: 'Bitte bestätige zuerst deine E-Mail-Adresse.',
        data: {'verificationRequired': true, 'email': 'max@bcube.at'},
      ),
    );
    await pumpApp(tester, await overrides());
    await openLogin(tester);
    await tester.enterText(field('E-Mail'), 'max@bcube.at');
    await tester.enterText(field('Passwort'), 'lang-genug');
    await tapButton(tester, 'Anmelden');

    expect(storage.session, isNull);
    expect(find.text('E-Mail-Adresse bestätigen'), findsWidgets);
    await tapButton(tester, 'Zurück zur Anmeldung');
    expect(find.text('E-Mail-Adresse bestätigen'), findsNothing);
    expect(storage.session, isNull);
  });

  group('password reset', () {
    testWidgets('email -> pasted code -> new password -> back at login', (tester) async {
      when(() => auth.requestPasswordReset('max@bcube.at')).thenAnswer((_) async => 'Code erfolgreich gesendet');
      when(() => auth.verifyResetCode(email: 'max@bcube.at', code: '123456')).thenAnswer((_) async => 'reset-token');
      when(() => auth.changePassword(email: 'max@bcube.at', resetToken: 'reset-token', password: 'neu-und-lang'))
          .thenAnswer((_) async => 'Neues Passwort gespeichert');

      await pumpApp(tester, await overrides());
      await openLogin(tester);
      await tapButton(tester, 'Passwort vergessen?');

      await tester.enterText(field('E-Mail'), 'max@bcube.at');
      await tapButton(tester, 'Code senden');
      expect(find.text('Wir haben einen 6-stelligen Code an max@bcube.at gesendet.'), findsOneWidget);

      // Pasting "123 456" fills all six boxes and submits by itself.
      await tester.enterText(find.byType(TextField).last, '123 456');
      await tester.pumpAndSettle();
      verify(() => auth.verifyResetCode(email: 'max@bcube.at', code: '123456')).called(1);

      await tester.enterText(field('Neues Passwort'), 'neu-und-lang');
      await tester.enterText(field('Passwort wiederholen'), 'anders');
      await tapButton(tester, 'Passwort speichern');
      expect(find.text('Die Passwörter stimmen nicht überein.'), findsOneWidget);

      await tester.enterText(field('Passwort wiederholen'), 'neu-und-lang');
      await tapButton(tester, 'Passwort speichern');

      expect(find.text('Neues Passwort gespeichert'), findsOneWidget);
      expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);
    });

    testWidgets('a wrong code shows the backend message and stays', (tester) async {
      when(() => auth.requestPasswordReset(any())).thenAnswer((_) async => 'gesendet');
      when(
        () => auth.verifyResetCode(
          email: any(named: 'email'),
          code: any(named: 'code'),
        ),
      ).thenThrow(const ApiException(ApiErrorKind.badRequest, serverMessage: 'Ungültiger Code'));

      await pumpApp(tester, await overrides());
      await openLogin(tester);
      await tapButton(tester, 'Passwort vergessen?');
      await tester.enterText(field('E-Mail'), 'max@bcube.at');
      await tapButton(tester, 'Code senden');
      await tester.enterText(find.byType(TextField).last, '000000');
      await tester.pumpAndSettle();

      expect(find.text('Ungültiger Code'), findsOneWidget);
      expect(find.text('Code eingeben'), findsOneWidget);
    });

    testWidgets('opening a later step directly offers a restart', (tester) async {
      await pumpApp(tester, await overrides());
      await openLogin(tester);
      GoRouter.of(tester.element(find.byType(Scaffold).first)).go(AppRoutes.resetNewPassword);
      await tester.pumpAndSettle();
      expect(find.text('Zurücksetzen neu starten'), findsOneWidget);
    });
  });

  group('Google', () {
    testWidgets('incomplete profile -> complete-profile screen -> saved -> user tabs', (tester) async {
      when(() => google.signIn()).thenAnswer((_) async => const Session(token: 'g', user: googleUser));
      when(
        () => users.updateOwnProfile(
          user: any(named: 'user'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
          street: any(named: 'street'),
          plz: any(named: 'plz'),
          city: any(named: 'city'),
          country: any(named: 'country'),
        ),
      ).thenAnswer((_) async => googleUser.copyWith(phone: '+43 664 7654321'));

      await pumpApp(tester, await overrides());
      await openLogin(tester);
      await tapButton(tester, 'Mit Google anmelden');

      expect(find.text('Profil vervollständigen'), findsOneWidget);
      expect(find.text('gina@gmail.com'), findsOneWidget);
      // What Google provided is pre-filled.
      expect(find.widgetWithText(TextFormField, 'Gina'), findsOneWidget);

      await tapButton(tester, 'Speichern und weiter');
      expect(find.text('Bitte gib eine gültige Telefonnummer ein.'), findsOneWidget);

      await tester.enterText(field('Telefonnummer'), '+43 664 7654321');
      await tester.enterText(field('Straße und Hausnummer'), 'Hauptstraße 1');
      await tester.enterText(field('PLZ'), '1100');
      await tester.enterText(field('Ort'), 'Wien');
      await tapButton(tester, 'Speichern und weiter');

      verify(
        () => users.updateOwnProfile(
          user: googleUser,
          firstName: 'Gina',
          lastName: 'Google',
          phone: '+43 664 7654321',
          street: 'Hauptstraße 1',
          plz: '1100',
          city: 'Wien',
          country: 'Österreich',
        ),
      ).called(1);
      expect(find.text('Cubes'), findsWidgets);
      expect(storage.session?.user.phone, '+43 664 7654321');
    });

    testWidgets('closing the browser changes nothing', (tester) async {
      when(() => google.signIn()).thenAnswer((_) async => null);
      await pumpApp(tester, await overrides());
      await openLogin(tester);
      await tapButton(tester, 'Mit Google anmelden');
      expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);
      expect(find.text('Die Anmeldung mit Google ist fehlgeschlagen.'), findsNothing);
    });

    testWidgets('unverified Google email is explained', (tester) async {
      when(() => google.signIn()).thenThrow(const GoogleSignInException('oauth_email_unverified'));
      await pumpApp(tester, await overrides());
      await openLogin(tester);
      await tapButton(tester, 'Mit Google anmelden');
      expect(find.text('Deine Google-E-Mail-Adresse ist nicht bestätigt.'), findsOneWidget);
    });
  });

  testWidgets('changed terms: asked after the start, accepted, then the tabs', (tester) async {
    const pending = User(
      id: 1,
      email: 'max@bcube.at',
      role: UserRole.user,
      firstName: 'Max',
      lastName: 'Muster',
      phone: '+43 660 1',
      termsAccepted: false,
    );
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => pending);
    when(() => users.acceptTerms()).thenAnswer((_) async => pending.copyWith(termsAccepted: true));
    storage.session = const Session(token: 't', user: pending);
    await pumpApp(tester, await overrides());

    expect(find.text('Nutzungsbedingungen'), findsOneWidget);
    expect(find.widgetWithText(TextFormField, 'Telefonnummer'), findsNothing, reason: 'the profile is complete');
    await tapButton(tester, 'Zustimmen');
    expect(find.text('Bitte bestätige, dass du mindestens 18 Jahre alt bist.'), findsOneWidget);
    verifyNever(() => users.acceptTerms());

    await tester.tap(find.byType(Checkbox).first);
    await tester.tap(find.byType(Checkbox).last);
    await tapButton(tester, 'Zustimmen');

    verify(() => users.acceptTerms()).called(1);
    expect(find.text('Cubes'), findsWidgets);
    expect(storage.session?.user.termsAccepted, isTrue);
  });

  testWidgets('logout from complete-profile returns to login', (tester) async {
    when(() => users.getUser(3, token: 'g')).thenAnswer((_) async => googleUser);
    storage.session = const Session(token: 'g', user: googleUser);
    await pumpApp(tester, await overrides());
    expect(find.text('Profil vervollständigen'), findsOneWidget);

    await tester.ensureVisible(find.text('Abmelden'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);
  });
}

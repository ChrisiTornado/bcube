import 'package:app/app/routes.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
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
    testWidgets('requires the terms, then signs in and shows the welcome', (tester) async {
      when(
        () => auth.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
        ),
      ).thenAnswer(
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

      expect(find.text('Das Passwort muss mindestens 8 Zeichen lang sein.'), findsOneWidget);
      expect(find.text('Bitte stimme den AGB zu.'), findsOneWidget);
      verifyNever(
        () => auth.register(
          email: any(named: 'email'),
          password: any(named: 'password'),
          firstName: any(named: 'firstName'),
          lastName: any(named: 'lastName'),
          phone: any(named: 'phone'),
        ),
      );

      await tester.enterText(field('Passwort'), 'lang-genug');
      await tester.tap(find.byType(Checkbox));
      await tapButton(tester, 'Konto erstellen');

      verify(
        () => auth.register(
          email: 'max@bcube.at',
          password: 'lang-genug',
          firstName: 'Max',
          lastName: 'Muster',
          phone: '+43 660 1234567',
        ),
      ).called(1);
      expect(find.text('Registrierung erfolgreich!'), findsOneWidget);
      expect(find.text('Cubes'), findsWidgets);
      expect(storage.session?.token, 't');
    });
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
      await tapButton(tester, 'Speichern und weiter');

      verify(
        () => users.updateOwnProfile(user: googleUser, firstName: 'Gina', lastName: 'Google', phone: '+43 664 7654321'),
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

  testWidgets('logout from complete-profile returns to login', (tester) async {
    when(() => users.getUser(3, token: 'g')).thenAnswer((_) async => googleUser);
    storage.session = const Session(token: 'g', user: googleUser);
    await pumpApp(tester, await overrides());
    expect(find.text('Profil vervollständigen'), findsOneWidget);

    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);
  });
}

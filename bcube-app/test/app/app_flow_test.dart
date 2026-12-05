import 'package:app/app/app.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/vienna_time.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

void main() {
  setUpAll(() async {
    ViennaTime.init();
    await initializeDateFormatting('de_AT');
  });

  Future<void> pumpApp(WidgetTester tester, List<Override> overrides) async {
    // A phone-sized screen so the bottom navigation has room.
    tester.view.physicalSize = const Size(1170, 2532);
    tester.view.devicePixelRatio = 3;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(ProviderScope(overrides: overrides, child: const BcubeApp()));
    await tester.pumpAndSettle();
  }

  testWidgets('signed out -> login; login as user -> user tabs; logout -> login', (tester) async {
    final auth = MockAuthRepository();
    when(() => auth.login(email: 'max@bcube.at', password: 'geheim'))
        .thenAnswer((_) async => const Session(token: 't', user: testUser));

    await pumpApp(tester, await testOverrides(storage: InMemorySessionStorage(), auth: auth));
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
    expect(find.text('Nutzer'), findsNothing);

    await tester.tap(find.byIcon(Icons.settings_rounded));
    await tester.pumpAndSettle();
    expect(find.text('Max Muster'), findsOneWidget);

    await tester.tap(find.bySemanticsLabel('Abmelden'));
    await tester.pumpAndSettle();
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

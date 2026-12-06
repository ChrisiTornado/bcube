import 'package:app/core/models/studio.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// Guests browse like on the web: cubes, details with free times, the map; booking and the
/// personal tabs ask them to sign in, and signing in comes back to where they were.
const _studio = Studio(
  id: 1,
  smartlockId: 5,
  name: 'bcube Hauptbahnhof',
  street: 'Alfred-Adler-Straße 55',
  plz: 1100,
  city: 'Wien',
  hourlyRateCents: 1500,
  isActive: true,
);

void main() {
  setUpAll(initAppForTests);

  late final now = CalendarDate(2026, 12, 8).atMinutes(9 * 60);

  Future<(MockAuthRepository, FakeBookingRepository)> startAsGuest(WidgetTester tester) async {
    final auth = MockAuthRepository();
    when(
      () => auth.login(email: 'max@bcube.at', password: 'geheim'),
    ).thenAnswer((_) async => (session: const Session(token: 't', user: testUser), message: 'Willkommen zurück Max!'));
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    final bookings = FakeBookingRepository();
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(),
        auth: auth,
        users: users,
        studios: FakeStudioRepository(const [_studio]),
        bookings: bookings,
        now: now,
      ),
    );
    return (auth, bookings);
  }

  Future<void> signIn(WidgetTester tester) async {
    await tester.enterText(find.byType(TextFormField).at(0), 'max@bcube.at');
    await tester.enterText(find.byType(TextFormField).at(1), 'geheim');
    await tester.tap(find.bySemanticsLabel('Anmelden').last);
    await tester.pumpAndSettle();
  }

  testWidgets('a guest sees the cubes and free times; booking signs in and continues to the checkout', (tester) async {
    final (_, bookings) = await startAsGuest(tester);
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget, reason: 'guests start on the cubes');

    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.bySemanticsLabel('Zum Buchen anmelden'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.bySemanticsLabel('Weiter'), findsNothing);
    expect(find.text('3 Std. · ${formatEuro(4500)}'), findsOneWidget, reason: 'the range is chosen as a guest');

    await tapButton(tester, 'Zum Buchen anmelden');
    expect(find.text('Melde dich mit deinem bcube-Konto an.'), findsOneWidget);
    await signIn(tester);

    expect(find.text('Buchung prüfen'), findsOneWidget, reason: 'back to the checkout');
    expect(find.text('12:00 – 15:00'), findsOneWidget, reason: 'with the range chosen before');
    await tapButton(tester, 'Zahlungspflichtig buchen');
    expect(bookings.created, hasLength(1));
  });

  testWidgets('bookings and calendar ask a guest to sign in and come back after it', (tester) async {
    await startAsGuest(tester);

    await tester.tap(find.text('Kalender').last);
    await tester.pumpAndSettle();
    expect(find.text('Deine Sessions im Kalender'), findsOneWidget);

    await tester.tap(find.text('Buchungen').last);
    await tester.pumpAndSettle();
    expect(find.text('Melde dich an, um deine Buchungen zu sehen'), findsOneWidget);
    await tapButton(tester, 'Anmelden');
    await signIn(tester);

    expect(find.text('Melde dich an, um deine Buchungen zu sehen'), findsNothing);
    expect(find.text('Buchungen'), findsWidgets, reason: 'back on the bookings tab');
  });

  testWidgets('the login can be left to look around', (tester) async {
    await startAsGuest(tester);
    await openLogin(tester);
    await tester.tap(find.text('Ohne Anmeldung umsehen'));
    await tester.pumpAndSettle();
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);
  });
}

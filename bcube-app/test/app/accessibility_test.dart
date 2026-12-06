import 'package:app/core/models/booking.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';
import '../helpers/pump_app.dart';

/// Every main screen against Flutter's accessibility guidelines (tap target size, labelled
/// controls, text contrast), and once more at 200 % system text size, where a layout that
/// overflows fails the test.
const _studio = Studio(
  id: 1,
  smartlockId: 5,
  name: 'bcube Hauptbahnhof',
  street: 'Am Hauptbahnhof 1',
  plz: 1100,
  city: 'Wien',
  hourlyRateCents: 1500,
  isActive: true,
);

final _booking = Booking(
  id: 7,
  studio: _studio,
  user: testUser,
  date: CalendarDate(2026, 12, 10),
  start: CalendarDate(2026, 12, 10).atMinutes(12 * 60),
  end: CalendarDate(2026, 12, 10).atMinutes(14 * 60),
  status: BookingStatus.confirmed,
  accessCode: '482913',
);

void main() {
  setUpAll(initAppForTests);

  Future<void> open(WidgetTester tester, {User? user}) async {
    final users = MockUserRepository();
    if (user != null) when(() => users.getUser(user.id, token: 't')).thenAnswer((_) async => user);
    final studios = FakeStudioRepository(const [_studio]);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(user == null ? null : Session(token: 't', user: user)),
        users: users,
        studios: studios,
        adminStudios: FakeAdminStudioRepository(studios),
        bookings: FakeBookingRepository(existing: [_booking]),
        adminUsers: FakeAdminUserRepository(const [testUser]),
        now: CalendarDate(2026, 12, 8).atMinutes(9 * 60),
      ),
    );
  }

  Future<void> checkGuidelines(WidgetTester tester, String screen) async {
    await expectLater(tester, meetsGuideline(androidTapTargetGuideline), reason: screen);
    await expectLater(tester, meetsGuideline(iOSTapTargetGuideline), reason: screen);
    await expectLater(tester, meetsGuideline(labeledTapTargetGuideline), reason: screen);
    await expectLater(tester, meetsGuideline(textContrastGuideline), reason: screen);
  }

  /// Opens each tab (and the screen [details] opens from it, then back) and checks it.
  Future<void> visit(WidgetTester tester, Map<String, String?> tabsAndDetails, {bool guidelines = true}) async {
    for (final MapEntry(key: tab, value: detail) in tabsAndDetails.entries) {
      await tester.tap(find.text(tab).last);
      await tester.pumpAndSettle();
      if (guidelines) await checkGuidelines(tester, tab);
      if (detail != null) {
        expect(find.text(detail), findsWidgets, reason: 'on $tab');
        await tester.tap(find.text(detail).first);
        await tester.pumpAndSettle();
        if (guidelines) await checkGuidelines(tester, '$tab > $detail');
        // Tapping the open tab again goes back to its first screen.
        await tester.tap(find.text(tab).last);
        await tester.pumpAndSettle();
      }
    }
  }

  const userTabs = {
    'Cubes': 'bcube Hauptbahnhof',
    'Karte': null,
    'Buchungen': 'bcube Hauptbahnhof',
    'Kalender': null,
    'Einstellungen': null,
  };
  const adminTabs = {
    'Studios': 'bcube Hauptbahnhof',
    'Nutzer': 'Max Muster',
    'Buchungen': 'Max Muster',
    'Kalender': null,
    'Einstellungen': null,
  };

  for (final large in [false, true]) {
    final suffix = large ? ' at 200 % text' : '';

    testWidgets('sign-in screens$suffix', (tester) async {
      if (large) tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      await open(tester);
      await openLogin(tester);
      if (!large) await checkGuidelines(tester, 'Anmelden');
      await tapButton(tester, 'Registrieren');
      if (!large) await checkGuidelines(tester, 'Registrieren');
      semantics.dispose();
    });

    testWidgets('user screens$suffix', (tester) async {
      if (large) tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      await open(tester, user: testUser);
      await visit(tester, userTabs, guidelines: !large);
      semantics.dispose();
    });

    testWidgets('admin screens$suffix', (tester) async {
      if (large) tester.platformDispatcher.textScaleFactorTestValue = 2;
      addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
      final semantics = tester.ensureSemantics();
      await open(tester, user: testAdmin);
      await visit(tester, adminTabs, guidelines: !large);
      semantics.dispose();
    });
  }
}

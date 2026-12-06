import 'package:app/core/models/booking.dart';
import 'package:app/core/models/payment.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _studio = Studio(id: 1, smartlockId: 5, name: 'bcube Hauptbahnhof');
const _max = User(
  id: 1,
  email: 'max@bcube.at',
  role: UserRole.user,
  firstName: 'Max',
  lastName: 'Muster',
  phone: '+43 660 1',
);
const _eva = User(id: 3, email: 'eva@bcube.at', role: UserRole.user, firstName: 'Eva', lastName: 'Zett');

Booking _booking(int id, User? user, CalendarDate date) => Booking(
  id: id,
  studio: _studio,
  user: user,
  date: date,
  start: date.atMinutes(12 * 60),
  end: date.atMinutes(14 * 60),
  status: BookingStatus.confirmed,
  accessCode: '99$id',
);

void main() {
  setUpAll(initAppForTests);

  late List<Booking> bookings;
  setUp(
    () => bookings = [
      _booking(1, _max, CalendarDate(2026, 12, 10)),
      _booking(2, _eva, CalendarDate(2026, 12, 11)),
      _booking(3, null, CalendarDate(2026, 12, 12)),
    ],
  );

  Future<FakeBookingRepository> openAsAdmin(WidgetTester tester, String tab, {FakePaymentRepository? payments}) async {
    final repository = FakeBookingRepository(existing: bookings);
    final users = MockUserRepository();
    when(() => users.getUser(testAdmin.id, token: 't')).thenAnswer((_) async => testAdmin);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testAdmin)),
        users: users,
        studios: FakeStudioRepository(const [_studio]),
        bookings: repository,
        adminUsers: FakeAdminUserRepository(const [_max, _eva]),
        payments: payments,
        now: CalendarDate(2026, 12, 8).atMinutes(9 * 60),
      ),
    );
    // Phone width, tall enough for lists and details without scrolling.
    tester.view.physicalSize = const Size(1170, 4800);
    await tester.tap(find.text(tab).last);
    await tester.pumpAndSettle();
    return repository;
  }

  testWidgets("everyone's bookings with the customer; filter by user and reset", (tester) async {
    await openAsAdmin(tester, 'Buchungen');
    expect(find.text('Max Muster'), findsOneWidget);
    expect(find.text('Eva Zett'), findsOneWidget);
    expect(find.text('Konto gelöscht'), findsOneWidget);

    await tester.tap(find.text('Alle Nutzer'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextField, 'Name suchen'), 'zett');
    await tester.pumpAndSettle();
    expect(find.text('Muster, Max'), findsNothing);
    await tester.tap(find.text('Zett, Eva'));
    await tester.pumpAndSettle();

    expect(find.text('Eva Zett'), findsOneWidget);
    expect(find.text('Max Muster'), findsNothing);

    await tester.tap(find.text('Filter zurücksetzen'));
    await tester.pumpAndSettle();
    expect(find.text('Max Muster'), findsOneWidget);
  });

  testWidgets('details show the customer; the admin can cancel', (tester) async {
    final repository = await openAsAdmin(tester, 'Buchungen');
    await tester.tap(find.text('Max Muster'));
    await tester.pumpAndSettle();

    expect(find.text('KUNDE'), findsOneWidget);
    expect(find.text('max@bcube.at'), findsOneWidget);
    expect(find.text('+43 660 1'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Buchung stornieren'), 200, scrollable: find.byType(Scrollable).last);
    await tapButton(tester, 'Buchung stornieren');
    await tester.tap(find.text('Stornieren'));
    await tester.pumpAndSettle();
    expect(repository.cancelled, [1]);
  });

  testWidgets("admin calendar: everyone's bookings, opening details in the calendar tab", (tester) async {
    await openAsAdmin(tester, 'Kalender');
    expect(find.text('Max Muster'), findsOneWidget);
    expect(find.text('Eva Zett'), findsOneWidget);

    await tester.tap(find.text('Eva Zett'));
    await tester.pumpAndSettle();
    expect(find.text('Buchung #2'), findsOneWidget);
    expect(find.text('eva@bcube.at'), findsOneWidget);
  });

  testWidgets('admin refund: a share of the payment, adding up, booking unchanged', (tester) async {
    final payments = FakePaymentRepository(
      byBooking: {1: const Payment(id: 10, bookingId: 1, status: PaymentStatus.succeeded, finalAmountCents: 4000)},
    );
    final repository = await openAsAdmin(tester, 'Buchungen', payments: payments);
    await tester.tap(find.text('Max Muster'));
    await tester.pumpAndSettle();

    await tapButton(tester, 'Erstatten');
    await tester.tap(find.text('50 %'));
    await tester.pumpAndSettle();
    expect(find.text('Erstattet werden ${formatEuro(2000)}.'), findsOneWidget);
    await tester.tap(find.text('Erstatten').last);
    await tester.pumpAndSettle();

    expect(payments.refunds, [(1, 50)]);
    expect(find.text('Erstattung veranlasst.'), findsOneWidget);
    expect(find.text('Erstattet ${formatEuro(2000)}'), findsOneWidget);
    expect(repository.cancelled, isEmpty);

    // The rest can still be refunded; 100 % is capped at what is left.
    await tapButton(tester, 'Erstatten');
    expect(find.text('Erstattet werden ${formatEuro(2000)}.'), findsOneWidget);
    await tester.tap(find.text('Erstatten').last);
    await tester.pumpAndSettle();
    expect(find.text('Erstattet ${formatEuro(4000)}'), findsOneWidget);
    expect(find.bySemanticsLabel('Erstatten'), findsNothing, reason: 'nothing left to refund');
  });
}

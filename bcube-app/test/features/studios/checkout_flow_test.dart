import 'package:app/core/models/booking.dart';
import 'package:app/core/models/payment.dart';
import 'package:app/core/models/studio.dart';
import 'package:app/core/payments/payment_sheet.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _studio = Studio(id: 1, smartlockId: 5, name: 'bcube Hauptbahnhof', hourlyRateCents: 1500);

/// What the backend answers for a booking that still needs [amountDueCents] (0 = card check).
Booking Function(Studio, CalendarDate, int, int) _pending(int amountDueCents) =>
    (studio, date, start, end) => Booking(
      id: 77,
      studio: studio,
      date: date,
      start: date.atMinutes(start),
      end: date.atMinutes(end),
      status: BookingStatus.pending,
      clientSecret: amountDueCents == 0 ? 'seti_secret' : 'pi_secret',
      amountDueCents: amountDueCents,
    );

const _welcome = Voucher(
  id: 3,
  code: 'WELCOME-AB12',
  name: 'Willkommensgutschein',
  discountType: DiscountType.freeHours,
  discountHours: 3,
  requiresCardVerification: true,
);

void main() {
  setUpAll(initAppForTests);

  late final now = CalendarDate(2026, 12, 8).atMinutes(9 * 60); // default range: 12:00–15:00, € 45

  /// Signs in, opens the cube and goes to the checkout with the suggested range.
  Future<void> openCheckout(
    WidgetTester tester, {
    required FakeBookingRepository bookings,
    FakePaymentRepository? payments,
    FakePaymentSheet? sheet,
  }) async {
    final users = MockUserRepository();
    when(() => users.getUser(1, token: 't')).thenAnswer((_) async => testUser);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testUser)),
        users: users,
        studios: FakeStudioRepository(const [_studio]),
        bookings: bookings,
        payments: payments,
        paymentSheet: sheet,
        now: now,
      ),
    );
    await tester.tap(find.text('bcube Hauptbahnhof'));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(find.text('Weiter'), 200, scrollable: find.byType(Scrollable).last);
    await tapButton(tester, 'Weiter');
    expect(find.text('Buchung prüfen'), findsOneWidget);
  }

  void expectOnBookingsTab(WidgetTester tester) => expect(find.text('Buchung prüfen'), findsNothing);

  testWidgets('paid booking: sheet completes, webhook confirms after a while -> bookings tab', (tester) async {
    final bookings = FakeBookingRepository(
      createAnswer: _pending(4500),
      statuses: [BookingStatus.pending, BookingStatus.pending, BookingStatus.confirmed],
    );
    final sheet = FakePaymentSheet([PaymentSheetResult.completed]);
    // Saved cards: the sheet gets the user's Stripe customer.
    final payments = FakePaymentRepository()..wallet = (customerId: 'cus_1', sessionClientSecret: 'cuss_1');
    await openCheckout(tester, bookings: bookings, sheet: sheet, payments: payments);

    expect(
      find.text(
        'Kostenlos stornierbar bis 48 Stunden vor Beginn, bis 24 Stunden vorher werden 50 % erstattet, danach nichts.',
      ),
      findsOneWidget,
    );
    await tapButton(tester, 'Zahlungspflichtig buchen');

    expect(sheet.presented.single, (
      secret: 'pi_secret',
      setupOnly: false,
      customer: (customerId: 'cus_1', sessionClientSecret: 'cuss_1'),
      user: testUser,
    ), reason: 'the account goes along, so the sheet asks only for the card');
    expect(payments.walletSessions, [77]);
    expect(bookings.lookedUp, [77, 77, 77]);
    expect(payments.syncs, [77, 77, 77], reason: 'checked at Stripe before each look, no webhook needed');
    expect(find.text('bcube Hauptbahnhof erfolgreich gebucht'), findsOneWidget);
    expectOnBookingsTab(tester);

    // Back on the Cubes tab: the list, not the finished checkout.
    await tester.tap(find.text('Cubes').last);
    await tester.pumpAndSettle();
    expect(find.text('Buchung prüfen'), findsNothing);
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);
  });

  testWidgets('sheet closed: booking waits; paying again confirms it', (tester) async {
    final bookings = FakeBookingRepository(createAnswer: _pending(4500));
    final sheet = FakePaymentSheet([PaymentSheetResult.canceled, PaymentSheetResult.completed]);
    await openCheckout(tester, bookings: bookings, sheet: sheet);
    await tapButton(tester, 'Zahlungspflichtig buchen');

    expect(find.text('Zahlung offen'), findsOneWidget);
    expect(find.textContaining(formatEuro(4500)), findsWidgets);
    await tapButton(tester, 'Jetzt bezahlen');

    expect(sheet.presented, hasLength(2));
    expect(find.text('bcube Hauptbahnhof erfolgreich gebucht'), findsOneWidget);
  });

  testWidgets('declined card: Stripe message; discarding cancels and allows a new try', (tester) async {
    final bookings = FakeBookingRepository(createAnswer: _pending(4500));
    final sheet = FakePaymentSheet([const PaymentSheetException('Ihre Karte wurde abgelehnt.')]);
    await openCheckout(tester, bookings: bookings, sheet: sheet);
    await tapButton(tester, 'Zahlungspflichtig buchen');

    expect(find.text('Ihre Karte wurde abgelehnt.'), findsOneWidget);
    await tapButton(tester, 'Buchung verwerfen');
    expect(bookings.cancelled, [77]);
    expect(find.text('Die Buchung wurde verworfen.'), findsOneWidget);
    expect(find.bySemanticsLabel('Zahlungspflichtig buchen'), findsOneWidget);
  });

  testWidgets('back while unpaid: the booking is discarded and the checkout left', (tester) async {
    final bookings = FakeBookingRepository(createAnswer: _pending(4500));
    await openCheckout(tester, bookings: bookings);
    await tapButton(tester, 'Zahlungspflichtig buchen');
    expect(find.text('Zahlung offen'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(bookings.cancelled, [77]);
    expect(find.text('Buchung prüfen'), findsNothing);
    expect(find.text('Termin wählen'), findsOneWidget, reason: 'back on the cube');
  });

  testWidgets('payment failed at the backend: explained, back to the start', (tester) async {
    final bookings = FakeBookingRepository(createAnswer: _pending(4500), statuses: [BookingStatus.failed]);
    await openCheckout(tester, bookings: bookings, sheet: FakePaymentSheet([PaymentSheetResult.completed]));
    await tapButton(tester, 'Zahlungspflichtig buchen');

    expect(find.textContaining('Die Zahlung konnte nicht bestätigt werden.'), findsOneWidget);
    expect(find.bySemanticsLabel('Zahlungspflichtig buchen'), findsOneWidget);
  });

  testWidgets('confirmation slower than the polling window: told to check later', (tester) async {
    final bookings = FakeBookingRepository(createAnswer: _pending(4500), statuses: [BookingStatus.pending]);
    await openCheckout(tester, bookings: bookings, sheet: FakePaymentSheet([PaymentSheetResult.completed]));
    await tapButton(tester, 'Zahlungspflichtig buchen');

    expect(bookings.lookedUp, hasLength(8));
    expect(find.textContaining('Die Bestätigung dauert länger als erwartet.'), findsOneWidget);
    expectOnBookingsTab(tester);
  });

  testWidgets('welcome voucher chip: covers everything, card is checked without charge', (tester) async {
    final bookings = FakeBookingRepository(createAnswer: _pending(0));
    final payments = FakePaymentRepository(
      vouchers: const [_welcome],
      preview: (code) =>
          VoucherPreview(code: code, discountAmountCents: 4500, baseAmountCents: 4500, finalAmountCents: 0),
    );
    final sheet = FakePaymentSheet([PaymentSheetResult.canceled, PaymentSheetResult.completed]);
    await openCheckout(tester, bookings: bookings, payments: payments, sheet: sheet);

    await tester.tap(find.text('Willkommensgutschein'));
    await tester.pumpAndSettle();
    expect(payments.validated.single, (code: 'WELCOME-AB12', rate: 1500, minutes: 180));
    expect(find.text('Gutschein WELCOME-AB12'), findsOneWidget);
    expect(find.text(formatEuro(0)), findsOneWidget, reason: 'total after the voucher');

    await tapButton(tester, 'Jetzt buchen');
    expect(bookings.voucherCodes.single, 'WELCOME-AB12');
    expect(sheet.presented.single.setupOnly, isTrue);
    expect(sheet.presented.single.customer, isNull, reason: 'a card check takes a new card');
    expect(find.text('Kartenprüfung offen'), findsOneWidget);

    await tapButton(tester, 'Karte prüfen');
    expect(payments.cardChecks, [77]);
    expect(find.text('bcube Hauptbahnhof erfolgreich gebucht'), findsOneWidget);
  });

  testWidgets('typed voucher that does not apply: backend reason, booking without it', (tester) async {
    final bookings = FakeBookingRepository();
    final payments = FakePaymentRepository();
    await openCheckout(tester, bookings: bookings, payments: payments);

    await tester.enterText(find.widgetWithText(TextField, 'Gutscheincode'), 'FALSCH');
    await tapButton(tester, 'Einlösen');
    expect(find.text('Gutschein ungültig'), findsOneWidget);

    await tapButton(tester, 'Zahlungspflichtig buchen');
    expect(bookings.voucherCodes.single, isNull);
  });

  testWidgets('partial voucher can be removed again', (tester) async {
    final payments = FakePaymentRepository(
      preview: (code) =>
          VoucherPreview(code: code, discountAmountCents: 1000, baseAmountCents: 4500, finalAmountCents: 3500),
    );
    await openCheckout(tester, bookings: FakeBookingRepository(), payments: payments);

    await tester.enterText(find.widgetWithText(TextField, 'Gutscheincode'), 'MINUS10');
    await tapButton(tester, 'Einlösen');
    expect(find.text(formatEuro(3500)), findsOneWidget);

    await tester.tap(find.byTooltip('Gutschein entfernen'));
    await tester.pumpAndSettle();
    expect(find.text(formatEuro(4500)), findsOneWidget);
    expect(find.text('Gutschein MINUS10'), findsNothing);
  });
}

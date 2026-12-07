import 'package:app/core/models/payment.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

final _paid = Payment(
  id: 10,
  bookingId: 77,
  status: PaymentStatus.succeeded,
  finalAmountCents: 3500,
  baseAmountCents: 4500,
  discountAmountCents: 1000,
  studioName: 'bcube Hauptbahnhof',
  bookingDate: CalendarDate(2026, 12, 5),
  invoiceNumber: 'BC-2026-0001',
);

final _refunded = Payment(
  id: 11,
  bookingId: 78,
  status: PaymentStatus.partiallyRefunded,
  finalAmountCents: 4500,
  refundedAmountCents: 2250,
  studioName: 'bcube Westbahnhof',
  bookingDate: CalendarDate(2026, 11, 20),
);

void main() {
  setUpAll(initAppForTests);

  Future<void> openPayments(
    WidgetTester tester, {
    User user = testUser,
    FakePaymentRepository? payments,
    FakeInvoiceSharer? sharer,
  }) async {
    final users = MockUserRepository();
    when(() => users.getUser(user.id, token: 't')).thenAnswer((_) async => user);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(Session(token: 't', user: user)),
        users: users,
        payments: payments,
        invoiceSharer: sharer,
      ),
    );
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
  }

  testWidgets('settings -> history: amounts, statuses, voucher and refund', (tester) async {
    await openPayments(tester, payments: FakePaymentRepository(payments: [_paid, _refunded]));
    await tester.tap(find.text('Zahlungen'));
    await tester.pumpAndSettle();

    expect(find.text('Zahlungsverlauf'), findsOneWidget);
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);
    expect(find.text('05. Dezember, 2026'), findsOneWidget);
    expect(find.text(formatEuro(3500)), findsOneWidget);
    expect(find.text('Bezahlt'), findsOneWidget);
    expect(find.text('Gutschein −${formatEuro(1000)}'), findsOneWidget);
    expect(find.text('Teilweise erstattet'), findsOneWidget);
    expect(find.text('Erstattet ${formatEuro(2250)}'), findsOneWidget);
    expect(find.bySemanticsLabel('Rechnung'), findsOneWidget, reason: 'only the payment with an invoice number');
  });

  testWidgets('invoice: downloaded and handed to the share sheet', (tester) async {
    final payments = FakePaymentRepository(payments: [_paid]);
    final sharer = FakeInvoiceSharer();
    await openPayments(tester, payments: payments, sharer: sharer);
    await tester.tap(find.text('Zahlungen'));
    await tester.pumpAndSettle();

    await tapButton(tester, 'Rechnung');
    expect(payments.invoices, [10]);
    expect(sharer.shared.single.fileName, 'Rechnung-BC-2026-0001.pdf');
    expect(String.fromCharCodes(sharer.shared.single.pdf), '%PDF-10');
  });

  testWidgets('credit note of a refund: downloaded and shared', (tester) async {
    final refundedInvoiced = Payment(
      id: 12,
      bookingId: 79,
      status: PaymentStatus.partiallyRefunded,
      finalAmountCents: 4500,
      refundedAmountCents: 2250,
      studioName: 'bcube Hauptbahnhof',
      bookingDate: CalendarDate(2026, 12, 5),
      invoiceNumber: 'RE-2026-000012',
      creditNotes: const [CreditNote(id: 3, number: 'GS-2026-000003', amountCents: 2250)],
    );
    final payments = FakePaymentRepository(payments: [refundedInvoiced]);
    final sharer = FakeInvoiceSharer();
    await openPayments(tester, payments: payments, sharer: sharer);
    await tester.tap(find.text('Zahlungen'));
    await tester.pumpAndSettle();

    await tapButton(tester, 'Gutschrift ${formatEuro(2250)}');
    expect(payments.creditNotes, [(12, 3)]);
    expect(sharer.shared.single.fileName, 'GS-2026-000003.pdf');
  });

  testWidgets('invoice not available: the backend reason is shown', (tester) async {
    final payments = FakePaymentRepository(
      payments: [_paid],
      invoiceError: const ApiException(
        ApiErrorKind.badRequest,
        serverMessage: 'Für diese Zahlung liegt noch keine Rechnung vor',
      ),
    );
    await openPayments(tester, payments: payments);
    await tester.tap(find.text('Zahlungen'));
    await tester.pumpAndSettle();

    await tapButton(tester, 'Rechnung');
    expect(find.text('Für diese Zahlung liegt noch keine Rechnung vor'), findsOneWidget);
  });

  testWidgets('no payments yet: empty state', (tester) async {
    await openPayments(tester);
    await tester.tap(find.text('Zahlungen'));
    await tester.pumpAndSettle();
    expect(find.text('Noch keine Zahlungen'), findsOneWidget);
  });

  testWidgets('admins have their own payment history too (as on the web)', (tester) async {
    await openPayments(tester, user: testAdmin);
    expect(find.text('Zahlungen'), findsOneWidget);
    expect(find.text('Profil bearbeiten'), findsOneWidget);
  });
}

import 'package:app/core/models/payment.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/session/session.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/shared/format/formatters.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _eva = User(id: 3, email: 'eva@bcube.at', role: UserRole.user, firstName: 'Eva', lastName: 'Zett');

void main() {
  setUpAll(initAppForTests);

  late final summer = Voucher(
    id: 1,
    code: 'SOMMER25',
    name: 'Sommeraktion',
    discountType: DiscountType.percentage,
    discountPercentage: 25,
    maxRedemptionsPerUser: 1,
    maxRedemptionsTotal: 50,
    expiresAt: CalendarDate(2026, 12, 31).atMinutes(0),
  );
  const welcome = Voucher(
    id: 2,
    code: 'WELCOME',
    name: 'Willkommen',
    discountType: DiscountType.freeHours,
    discountHours: 1.5,
    maxRedemptionsPerUser: 1,
    requiresCardVerification: true,
  );
  const old = Voucher(
    id: 3,
    code: 'ALT',
    name: 'Alt',
    discountType: DiscountType.fixedAmount,
    discountAmountCents: 1000,
    maxRedemptionsPerUser: 2,
    active: false,
  );

  Future<void> signInAsAdmin(
    WidgetTester tester, {
    FakeAdminVoucherRepository? vouchers,
    FakePaymentRepository? payments,
  }) async {
    final users = MockUserRepository();
    when(() => users.getUser(any(), token: any(named: 'token')))
        .thenAnswer((call) async => call.positionalArguments.first == _eva.id ? _eva : testAdmin);
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testAdmin)),
        users: users,
        adminVouchers: vouchers,
        adminUsers: FakeAdminUserRepository(const [testAdmin, _eva]),
        payments: payments,
        now: CalendarDate(2026, 12, 8).atMinutes(9 * 60),
      ),
    );
    tester.view.physicalSize = const Size(1170, 4800);
  }

  Future<void> openVouchers(WidgetTester tester) async {
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Gutscheine'));
    await tester.pumpAndSettle();
  }

  testWidgets('list: discount, limits, expiry and state', (tester) async {
    await signInAsAdmin(tester, vouchers: FakeAdminVoucherRepository([summer, welcome, old]));
    await openVouchers(tester);

    expect(find.text('25 % Rabatt'), findsOneWidget);
    expect(find.text('1× pro Person, insgesamt 50×'), findsOneWidget);
    expect(find.text('Gültig bis 31.12.2026'), findsOneWidget);
    expect(find.text('1,5 Std. gratis'), findsOneWidget);
    expect(find.text('Kartenprüfung'), findsOneWidget);
    expect(find.text('${formatEuro(1000)} Rabatt'), findsOneWidget);
    expect(find.text('Deaktiviert'), findsOneWidget);
    expect(find.text('Deaktivieren'), findsNWidgets(2), reason: 'only on active vouchers');
  });

  testWidgets('deactivate after confirming', (tester) async {
    final vouchers = FakeAdminVoucherRepository([summer]);
    await signInAsAdmin(tester, vouchers: vouchers);
    await openVouchers(tester);

    await tester.tap(find.text('Deaktivieren'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Deaktivieren').last);
    await tester.pumpAndSettle();
    expect(vouchers.deactivated, [1]);
    expect(find.text('Deaktiviert'), findsOneWidget);
  });

  testWidgets('create: checks the value per type, sends one discount, shows it in the list', (tester) async {
    final vouchers = FakeAdminVoucherRepository();
    await signInAsAdmin(tester, vouchers: vouchers);
    await openVouchers(tester);
    await tapButton(tester, 'Neuer Gutschein');

    await tester.enterText(find.widgetWithText(TextFormField, 'Code'), 'winter10');
    await tester.enterText(find.widgetWithText(TextFormField, 'Bezeichnung'), 'Winteraktion');
    await tester.enterText(find.widgetWithText(TextFormField, 'Rabatt in %'), '150');
    await tapButton(tester, 'Gutschein anlegen');
    expect(find.text('Bitte eine Zahl von 1 bis 100 eingeben.'), findsOneWidget);
    expect(vouchers.created, isEmpty);

    await tester.tap(find.text('Betrag'));
    await tester.pumpAndSettle();
    await tester.enterText(find.widgetWithText(TextFormField, 'Betrag in €'), '7,50');
    await tester.enterText(find.widgetWithText(TextFormField, 'Einlösungen insgesamt (optional)'), '20');
    await tapButton(tester, 'Gutschein anlegen');

    expect(vouchers.created.single, {
      'code': 'winter10',
      'name': 'Winteraktion',
      'discountType': DiscountType.fixedAmount,
      'discountAmountCents': 750,
      'maxRedemptionsPerUser': 1,
      'maxRedemptionsTotal': 20,
      'expiresAt': null,
      'requiresCardVerification': false,
    });
    expect(find.text('Gutschein angelegt.'), findsOneWidget);
    expect(find.text('WINTER10'), findsOneWidget, reason: 'back on the list');
    expect(find.text('${formatEuro(750)} Rabatt'), findsOneWidget);
  });

  testWidgets("a user's payments from the users tab", (tester) async {
    final payments = FakePaymentRepository(
      payments: [
        Payment(
          id: 10,
          bookingId: 77,
          status: PaymentStatus.refunded,
          finalAmountCents: 3500,
          refundedAmountCents: 3500,
          studioName: 'bcube Hauptbahnhof',
          bookingDate: CalendarDate(2026, 12, 5),
        ),
      ],
    );
    await signInAsAdmin(tester, payments: payments);
    await tester.tap(find.text('Nutzer').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Eva Zett'));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Zahlungen ansehen');

    expect(find.text('Zahlungen von Eva Zett'), findsOneWidget);
    expect(find.text('Erstattet'), findsOneWidget);
    expect(payments.requestedUserIds, [3]);
  });
}

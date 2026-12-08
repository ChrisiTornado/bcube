import 'dart:typed_data';

import 'package:app/core/admin/admin_ops_repository.dart';
import 'package:app/core/models/payment.dart';
import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_envelope.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_riverpod/misc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

/// Saved cards, invoice address, email reminder, data export, and the admin's locks and audit log.
void main() {
  setUpAll(() {
    initAppForTests();
    registerFallbackValue(const BillingAddress());
  });

  late MockUserRepository users;
  late InMemorySessionStorage storage;

  Future<void> openSettings(
    WidgetTester tester, {
    User user = testUser,
    FakePaymentRepository? payments,
    FakeInvoiceSharer? sharer,
    List<Override> extra = const [],
  }) async {
    users = MockUserRepository();
    storage = InMemorySessionStorage(Session(token: 't', user: user));
    when(() => users.getUser(user.id, token: 't')).thenAnswer((_) async => user);
    await pumpApp(tester, [
      ...await testOverrides(storage: storage, users: users, payments: payments, invoiceSharer: sharer),
      ...extra,
    ]);
    await tester.tap(find.text('Einstellungen').last);
    await tester.pumpAndSettle();
  }

  /// The settings list builds lazily: scrolls it until [title] is there.
  Future<void> reveal(WidgetTester tester, String title) async {
    await tester.scrollUntilVisible(
      find.text(title),
      150,
      scrollable: find.descendant(of: find.byType(ListView), matching: find.byType(Scrollable)).first,
    );
    await tester.pumpAndSettle();
  }

  Future<void> open(WidgetTester tester, String title) async {
    await reveal(tester, title);
    await tester.tap(find.text(title));
    await tester.pumpAndSettle();
  }

  testWidgets('saved cards: listed, one removed after confirming', (tester) async {
    final payments = FakePaymentRepository()
      ..savedCards = const [
        SavedCard(id: 'pm_1', brand: 'visa', last4: '4242', expMonth: 4, expYear: 2029),
        SavedCard(id: 'pm_2', brand: 'mastercard', last4: '4444', expMonth: 12, expYear: 2030, wallet: 'google_pay'),
      ];
    await openSettings(tester, payments: payments);
    await open(tester, 'Zahlungsmethoden');

    expect(find.text('Visa •••• 4242'), findsOneWidget);
    expect(find.text('Gültig bis 12/30 · Google Pay'), findsOneWidget);

    await tester.tap(find.byTooltip('Entfernen').first);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Entfernen').last);
    await tester.pumpAndSettle();

    expect(payments.savedCards.map((card) => card.id), ['pm_2']);
    expect(find.text('Visa •••• 4242'), findsNothing);
  });

  testWidgets('invoice address: a company needs the address; saved and shown in the settings', (tester) async {
    await openSettings(tester);
    when(() => users.updateBilling(any())).thenAnswer(
      (call) async => (
        user: testUser.copyWith(billingAddress: call.positionalArguments.first as BillingAddress),
        message: 'Rechnungsadresse gespeichert',
      ),
    );
    await open(tester, 'Rechnungsadresse');

    await tester.enterText(find.widgetWithText(TextFormField, 'Firma'), 'Muster GmbH');
    await tapButton(tester, 'Speichern');
    expect(find.text('Bitte ausfüllen.'), findsWidgets);
    verifyNever(() => users.updateBilling(any()));

    await tester.enterText(find.widgetWithText(TextFormField, 'Straße und Hausnummer'), 'Hauptstraße 1');
    await tester.enterText(find.widgetWithText(TextFormField, 'Postleitzahl'), '1100');
    await tester.enterText(find.widgetWithText(TextFormField, 'Stadt'), 'Wien');
    await tapButton(tester, 'Speichern');

    final sent = verify(() => users.updateBilling(captureAny())).captured.single as BillingAddress;
    expect(
      sent,
      const BillingAddress(
        company: 'Muster GmbH',
        street: 'Hauptstraße 1',
        plz: '1100',
        city: 'Wien',
        country: 'Österreich',
      ),
    );
    expect(find.text('Muster GmbH · Hauptstraße 1, 1100 Wien'), findsOneWidget);
    expect(storage.session?.user.billingAddress?.company, 'Muster GmbH');
  });

  testWidgets('email reminder switched off; data export shared as JSON', (tester) async {
    final sharer = FakeInvoiceSharer();
    await openSettings(tester, sharer: sharer);
    when(() => users.updatePreferences(bookingReminders: false))
        .thenAnswer((_) async => testUser.copyWith(bookingReminders: false));
    when(() => users.exportData()).thenAnswer((_) async => Uint8List.fromList('{}'.codeUnits));

    await reveal(tester, 'Erinnerung per E-Mail');
    await tester.tap(find.text('Erinnerung per E-Mail'));
    await tester.pumpAndSettle();
    verify(() => users.updatePreferences(bookingReminders: false)).called(1);
    expect(storage.session?.user.bookingReminders, isFalse);

    await open(tester, 'Meine Daten herunterladen');
    expect(sharer.shared.single.fileName, 'bcube-daten.json');
  });

  testWidgets('admin: locks with their warnings, and the audit log', (tester) async {
    await openSettings(tester, user: testAdmin, extra: [adminOpsRepositoryProvider.overrideWithValue(_FakeAdminOps())]);

    await open(tester, 'Schlösser');
    expect(find.text('Haupteingang'), findsOneWidget);
    expect(find.textContaining('Batterie fast leer'), findsOneWidget);
    expect(find.textContaining('Nuki kennt dieses Schloss nicht'), findsOneWidget);
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await open(tester, 'Protokoll');
    expect(find.text('Cube „bcube Hauptbahnhof“ geändert: Preis'), findsOneWidget);
    expect(find.textContaining('Konto #9 (gelöscht)'), findsOneWidget);
  });
}

class _FakeAdminOps implements AdminOpsRepository {
  @override
  Future<LockOverview> getLocks() async => LockOverview.fromJson({
    'mock': false,
    'nukiReachable': true,
    'locks': [
      {
        'smartlockId': 42,
        'name': 'Haupteingang',
        'known': true,
        'state': 'Verriegelt',
        'online': true,
        'batteryCritical': true,
        'activeCodes': 2,
        'cubes': [
          {'id': 1, 'name': 'bcube Hauptbahnhof', 'active': true},
        ],
      },
      {'smartlockId': 7, 'known': false, 'activeCodes': 0, 'cubes': <Object>[]},
    ],
  });

  @override
  Future<PageResponse<AuditEntry>> getAuditPage({required int page, int size = 20}) async => PageResponse(
    totalPages: 1,
    content: [
      AuditEntry(
        id: 1,
        createdAt: DateTime.utc(2026, 12, 8, 9),
        actorId: 9,
        action: 'STUDIO_UPDATED',
        targetType: 'STUDIO',
        summary: 'Cube „bcube Hauptbahnhof“ geändert: Preis',
      ),
    ],
  );
}

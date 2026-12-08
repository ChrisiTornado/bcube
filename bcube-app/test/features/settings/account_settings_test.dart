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

/// Saved cards, the notification options, signing out, and the admin's locks and audit log.
void main() {
  setUpAll(() {
    initAppForTests();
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

  testWidgets('notifications: own screen; the email reminder switched off', (tester) async {
    await openSettings(tester);
    when(() => users.updatePreferences(bookingReminders: false))
        .thenAnswer((_) async => testUser.copyWith(bookingReminders: false));

    await open(tester, 'Benachrichtigungen');
    expect(find.text('Erinnerungen'), findsOneWidget);
    await tester.tap(find.text('Erinnerung per E-Mail'));
    await tester.pumpAndSettle();

    verify(() => users.updatePreferences(bookingReminders: false)).called(1);
    expect(storage.session?.user.bookingReminders, isFalse);
  });

  testWidgets('settings: no payment history, invoice address or data export; logout after confirming', (tester) async {
    await openSettings(tester);
    for (final gone in ['Zahlungen', 'Rechnungsadresse', 'Meine Daten herunterladen', 'Auf allen Geräten abmelden']) {
      expect(find.text(gone), findsNothing);
    }

    await reveal(tester, 'Abmelden');
    await tester.tap(find.text('Abmelden'));
    await tester.pumpAndSettle();
    expect(find.text('Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.'), findsOneWidget);
    await tester.tap(find.text('Abmelden').last);
    await tester.pumpAndSettle();

    expect(await storage.read(), isNull);
  });

  testWidgets('admin: locks with their warnings, and the audit log', (tester) async {
    final ops = _FakeAdminOps();
    await openSettings(tester, user: testAdmin, extra: [adminOpsRepositoryProvider.overrideWithValue(ops)]);

    await open(tester, 'Schlösser');
    expect(find.text('Haupteingang'), findsOneWidget);
    expect(find.textContaining('Batterie fast leer'), findsOneWidget);
    expect(find.textContaining('Nuki kennt dieses Schloss nicht'), findsOneWidget);
    expect(find.text('bcube Hauptbahnhof'), findsOneWidget);
    expect(find.byKey(const ValueKey('open-lock-7')), findsNothing, reason: 'Nuki does not know lock 7');

    await tester.ensureVisible(find.byKey(const ValueKey('open-lock-42')));
    await tester.tap(find.byKey(const ValueKey('open-lock-42')));
    await tester.pumpAndSettle();
    final confirm = find.byKey(const ValueKey('open-lock-confirm'));
    expect(tester.widget<TextButton>(confirm).onPressed, isNull, reason: 'no reason, no opening');
    await tester.enterText(find.byKey(const ValueKey('open-lock-reason')), 'Code geht nicht');
    await tester.pump();
    await tester.tap(confirm);
    await tester.pumpAndSettle();
    expect(ops.opened, [(42, 'Code geht nicht')]);
    expect(find.text('Tür geöffnet'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    await open(tester, 'Protokoll');
    expect(find.text('Cube „bcube Hauptbahnhof“ geändert: Preis'), findsOneWidget);
    expect(find.textContaining('Konto #9 (gelöscht)'), findsOneWidget);
  });
}

class _FakeAdminOps implements AdminOpsRepository {
  final opened = <(int, String)>[];

  @override
  Future<({bool mock, String message})> openLock(int smartlockId, String reason) async {
    opened.add((smartlockId, reason));
    return (mock: false, message: 'Tür geöffnet');
  }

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

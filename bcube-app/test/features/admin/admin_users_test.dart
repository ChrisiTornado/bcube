import 'package:app/core/models/user.dart';
import 'package:app/core/network/api_exception.dart';
import 'package:app/core/session/session.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

const _eva = User(
  id: 3,
  email: 'eva@bcube.at',
  role: UserRole.user,
  firstName: 'Eva',
  lastName: 'Zett',
  phone: '+43 660 3',
);
const _gina = User(
  id: 4,
  email: 'gina@gmail.com',
  role: UserRole.user,
  firstName: 'Gina',
  lastName: 'Google',
  phone: '+43 660 4',
  authProvider: 'GOOGLE',
);

void main() {
  setUpAll(initAppForTests);

  late FakeAdminUserRepository admins;

  Future<void> openUsers(WidgetTester tester) async {
    admins = FakeAdminUserRepository(const [testAdmin, _eva, _gina]);
    final users = MockUserRepository();
    when(() => users.getUser(any(), token: any(named: 'token')))
        .thenAnswer((call) async => admins.users.firstWhere((user) => user.id == call.positionalArguments.first));
    await pumpApp(
      tester,
      await testOverrides(
        storage: InMemorySessionStorage(const Session(token: 't', user: testAdmin)),
        users: users,
        adminUsers: admins,
      ),
    );
    tester.view.physicalSize = const Size(1170, 4800);
    await tester.tap(find.text('Nutzer').last);
    await tester.pumpAndSettle();
  }

  Future<void> openUser(WidgetTester tester, String name) async {
    await tester.tap(find.text(name));
    await tester.pumpAndSettle();
  }

  testWidgets('list: name, email, role and Google tag', (tester) async {
    await openUsers(tester);
    expect(find.text('Eva Zett'), findsOneWidget);
    expect(find.text('eva@bcube.at'), findsOneWidget);
    expect(find.text('Administrator'), findsOneWidget, reason: 'the admin');
    expect(find.text('Google-Konto'), findsOneWidget);
  });

  testWidgets('make a user admin: saved with the role, list updated', (tester) async {
    await openUsers(tester);
    await openUser(tester, 'Eva Zett');
    expect(find.text('Nutzer #3'), findsOneWidget);

    await tester.tap(find.byType(SwitchListTile));
    await tester.pumpAndSettle();
    await tapButton(tester, 'Speichern');
    expect(admins.updated.single, (id: 3, isAdmin: true));
    expect(find.text('Nutzer gespeichert.'), findsOneWidget);

    await tester.binding.handlePopRoute();
    await tester.pumpAndSettle();
    expect(find.text('Administrator'), findsNWidgets(2));
  });

  testWidgets('delete refused with open bookings; deleted otherwise', (tester) async {
    await openUsers(tester);
    await openUser(tester, 'Eva Zett');
    admins.deleteError = const ApiException(ApiErrorKind.conflict, serverMessage: 'User hat noch offene Buchungen');

    await tapButton(tester, 'Nutzer löschen');
    await tester.tap(find.text('Nutzer löschen').last);
    await tester.pumpAndSettle();
    expect(find.text('User hat noch offene Buchungen'), findsOneWidget);
    expect(admins.deleted, isEmpty);

    admins.deleteError = null;
    await tapButton(tester, 'Nutzer löschen');
    await tester.tap(find.text('Nutzer löschen').last);
    await tester.pumpAndSettle();
    expect(admins.deleted, [3]);
    expect(find.text('Nutzer gelöscht.'), findsOneWidget);
    expect(find.text('Eva Zett'), findsNothing, reason: 'back on the reloaded list');
  });

  testWidgets('own account: role and delete locked, link to the profile', (tester) async {
    await openUsers(tester);
    await openUser(tester, 'Ada Admin');
    expect(find.textContaining('dein eigenes Konto'), findsOneWidget);
    expect(tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged, isNull);
    expect(find.bySemanticsLabel('Nutzer löschen'), findsNothing);

    await tapButton(tester, 'Zum Profil');
    expect(find.text('Persönliche Daten'), findsWidgets);
  });
}

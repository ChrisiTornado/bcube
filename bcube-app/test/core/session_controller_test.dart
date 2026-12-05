import 'package:app/core/session/session.dart';
import 'package:app/core/session/session_controller.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fakes.dart';

void main() {
  const stored = Session(token: 'stored-token', user: testUser);

  Future<ProviderContainer> containerWith(
    InMemorySessionStorage storage,
    MockUserRepository users, {
    bool installed = true,
  }) async {
    final container = ProviderContainer(
      overrides: await testOverrides(storage: storage, users: users, installed: installed),
    );
    addTearDown(container.dispose);
    return container;
  }

  test('no stored session -> signed out', () async {
    final container = await containerWith(InMemorySessionStorage(), MockUserRepository());
    expect(await container.read(sessionControllerProvider.future), isNull);
  });

  test('restores and refreshes the user with the stored token', () async {
    final users = MockUserRepository();
    final fresh = testUser.copyWith(firstName: 'Maximilian');
    when(() => users.getUser(1, token: 'stored-token')).thenAnswer((_) async => fresh);
    final storage = InMemorySessionStorage(stored);

    final container = await containerWith(storage, users);
    final session = await container.read(sessionControllerProvider.future);

    expect(session?.user.firstName, 'Maximilian');
    expect(storage.session?.user.firstName, 'Maximilian');
  });

  test('rejected token -> signed out and storage cleared', () async {
    final users = MockUserRepository();
    when(() => users.getUser(any(), token: any(named: 'token'))).thenThrow(unauthorized);
    final storage = InMemorySessionStorage(stored);

    final container = await containerWith(storage, users);

    expect(await container.read(sessionControllerProvider.future), isNull);
    expect(storage.session, isNull);
  });

  test('offline -> keeps the cached session', () async {
    final users = MockUserRepository();
    when(() => users.getUser(any(), token: any(named: 'token'))).thenThrow(offline);

    final container = await containerWith(InMemorySessionStorage(stored), users);

    expect(await container.read(sessionControllerProvider.future), stored);
  });

  test('first start after install ignores a leftover Keychain session', () async {
    final storage = InMemorySessionStorage(stored);
    final container = await containerWith(storage, MockUserRepository(), installed: false);

    expect(await container.read(sessionControllerProvider.future), isNull);
    expect(storage.session, isNull);
  });

  test('start and logout persist', () async {
    final storage = InMemorySessionStorage();
    final container = await containerWith(storage, MockUserRepository());
    await container.read(sessionControllerProvider.future);
    final controller = container.read(sessionControllerProvider.notifier);

    await controller.start(stored);
    expect(storage.session, stored);
    expect(container.read(sessionControllerProvider).value, stored);

    await controller.logout();
    expect(storage.session, isNull);
    expect(container.read(sessionControllerProvider).value, isNull);
  });
}

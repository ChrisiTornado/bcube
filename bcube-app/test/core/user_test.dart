import 'package:app/core/models/user.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('User.fromJson', () {
    test('reads role from JwtResponse', () {
      final user = User.fromJson({'id': 1, 'email': 'a@b.at', 'role': 'ADMIN', 'token': 't'});
      expect(user.role, UserRole.admin);
    });

    test('falls back to isAdmin from UserResponse', () {
      expect(User.fromJson({'id': 1, 'email': 'a@b.at', 'isAdmin': true}).role, UserRole.admin);
      expect(User.fromJson({'id': 1, 'email': 'a@b.at', 'isAdmin': false}).role, UserRole.user);
      expect(User.fromJson({'id': 1, 'email': 'a@b.at'}).role, UserRole.user);
    });

    test('round-trips through toJson (used by the session storage)', () {
      const user = User(id: 3, email: 'a@b.at', role: UserRole.admin, firstName: 'Ada', lastName: 'L');
      expect(User.fromJson(user.toJson()), user);
    });
  });

  group('display helpers', () {
    test('displayName falls back to email', () {
      expect(
        const User(id: 1, email: 'a@b.at', role: UserRole.user, firstName: 'Max', lastName: 'Muster').displayName,
        'Max Muster',
      );
      expect(const User(id: 1, email: 'a@b.at', role: UserRole.user, firstName: ' ').displayName, 'a@b.at');
    });

    test('initials use the first two name parts, else the email', () {
      expect(
        const User(id: 1, email: 'a@b.at', role: UserRole.user, firstName: 'anna maria', lastName: 'x').initials,
        'AM',
      );
      expect(const User(id: 1, email: 'zoe@b.at', role: UserRole.user).initials, 'ZO');
    });
  });
}

import '../models/user.dart';

class Session {
  const Session({required this.token, required this.user});

  final String token;
  final User user;

  Session copyWith({String? token, User? user}) => Session(token: token ?? this.token, user: user ?? this.user);

  @override
  bool operator ==(Object other) => other is Session && other.token == token && other.user == user;

  @override
  int get hashCode => Object.hash(token, user);
}

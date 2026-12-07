import '../models/user.dart';

class Session {
  const Session({required this.token, required this.user, this.refreshToken});

  /// Short-lived access token (15 minutes).
  final String token;

  /// Renews [token] (`POST /api/auth/refresh`); replaced on every use. Null for sessions stored by
  /// an older app version: those end when their token runs out.
  final String? refreshToken;
  final User user;

  Session copyWith({String? token, String? refreshToken, User? user}) =>
      Session(token: token ?? this.token, refreshToken: refreshToken ?? this.refreshToken, user: user ?? this.user);

  @override
  bool operator ==(Object other) =>
      other is Session && other.token == token && other.refreshToken == refreshToken && other.user == user;

  @override
  int get hashCode => Object.hash(token, refreshToken, user);
}

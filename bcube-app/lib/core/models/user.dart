import 'package:freezed_annotation/freezed_annotation.dart';

part 'user.freezed.dart';
part 'user.g.dart';

enum UserRole {
  @JsonValue('USER')
  user,
  @JsonValue('ADMIN')
  admin,
}

@freezed
abstract class User with _$User {
  const User._();

  const factory User({
    required int id,
    required String email,
    required UserRole role,
    String? firstName,
    String? lastName,
    String? phone,

    /// `LOCAL` or `GOOGLE`; Google accounts keep the name and email Google provided.
    String? authProvider,
  }) = _User;

  /// Some responses carry `role`, others only `isAdmin` (same fallback as the iOS model).
  factory User.fromJson(Map<String, dynamic> json) =>
      _$UserFromJson({...json, 'role': json['role'] ?? (json['isAdmin'] == true ? 'ADMIN' : 'USER')});

  bool get isAdmin => role == UserRole.admin;

  bool get isGoogleAccount => authProvider == 'GOOGLE';

  /// Google sign-in never provides a phone number (and sometimes no name). Until these are set
  /// the app only allows the complete-profile screen, as the web app's profileCompleteGuard does:
  /// bookings and payments rely on them.
  bool get isProfileComplete => [firstName, lastName, phone].every((value) => (value?.trim() ?? '').isNotEmpty);

  String get displayName {
    final name = [
      firstName,
      lastName,
    ].whereType<String>().map((part) => part.trim()).where((part) => part.isNotEmpty).join(' ');
    return name.isEmpty ? email : name;
  }

  String get initials {
    final parts = [
      firstName,
      lastName,
    ].whereType<String>().expand((part) => part.split(' ')).where((part) => part.isNotEmpty).toList();
    if (parts.isNotEmpty) {
      return parts.take(2).map((part) => part[0].toUpperCase()).join();
    }
    return email.substring(0, email.length < 2 ? email.length : 2).toUpperCase();
  }
}

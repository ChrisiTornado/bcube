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

    /// `LOCAL`, `GOOGLE` or `APPLE`; Google and Apple accounts keep the name and email they provided.
    String? authProvider,

    /// False: the current terms (and the age) still have to be accepted; null = not known.
    bool? termsAccepted,

    /// The address (asked at registration, printed on invoices).
    String? street,
    String? plz,
    String? city,
    String? country,

    /// From user-service: name, phone and address are there; null = not known (older session).
    bool? profileComplete,

    /// The reminder email before a booking.
    @Default(true) bool bookingReminders,

    /// False: an e-mail sign-up that hasn't entered the code from the confirmation mail yet
    /// (booking is blocked by the server); null = not known.
    bool? emailVerified,

    /// `de` or `en`: the account's language (set in the app or on the web; emails use it).
    String? language,
  }) = _User;

  /// Some responses carry `role`, others only `isAdmin` (same fallback as the iOS model).
  factory User.fromJson(Map<String, dynamic> json) =>
      _$UserFromJson({...json, 'role': json['role'] ?? (json['isAdmin'] == true ? 'ADMIN' : 'USER')});

  bool get isAdmin => role == UserRole.admin;

  bool get isGoogleAccount => authProvider == 'GOOGLE';

  bool get isAppleAccount => authProvider == 'APPLE';

  /// Google and Apple provide name and email; they can't be edited here and there is no password.
  bool get isProviderAccount => isGoogleAccount || isAppleAccount;

  /// The address still has to be confirmed with the mailed code.
  bool get needsEmailVerification => emailVerified == false;

  /// Google sign-in never provides a phone number or an address (and sometimes no name), and
  /// accounts from before the address was asked for have none. Until these are set the app only
  /// allows the complete-profile screen, as the web app's profileCompleteGuard does.
  bool get isProfileComplete => hasProfileFields && termsAccepted != false;

  /// Name, phone and address are there (user-service says so; the terms are a separate part of
  /// the same screen).
  bool get hasProfileFields =>
      profileComplete ?? [firstName, lastName, phone].every((value) => (value?.trim() ?? '').isNotEmpty);

  /// Street, postcode, city and country are all there.
  bool get hasAddress => [street, plz, city, country].every((value) => (value?.trim() ?? '').isNotEmpty);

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

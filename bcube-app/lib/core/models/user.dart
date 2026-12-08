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

    /// False: the current terms (and the age) still have to be accepted; null = not known.
    bool? termsAccepted,
    BillingAddress? billingAddress,

    /// The reminder email before a booking.
    @Default(true) bool bookingReminders,
  }) = _User;

  /// Some responses carry `role`, others only `isAdmin` (same fallback as the iOS model).
  factory User.fromJson(Map<String, dynamic> json) =>
      _$UserFromJson({...json, 'role': json['role'] ?? (json['isAdmin'] == true ? 'ADMIN' : 'USER')});

  bool get isAdmin => role == UserRole.admin;

  bool get isGoogleAccount => authProvider == 'GOOGLE';

  /// Google sign-in never provides a phone number (and sometimes no name). Until these are set
  /// the app only allows the complete-profile screen, as the web app's profileCompleteGuard does:
  /// bookings and payments rely on them.
  bool get isProfileComplete => hasProfileFields && termsAccepted != false;

  /// Name and phone are there (the terms are a separate part of the same screen).
  bool get hasProfileFields => [firstName, lastName, phone].every((value) => (value?.trim() ?? '').isNotEmpty);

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

/// Optional, printed on invoices (company, VAT ID, address).
@freezed
abstract class BillingAddress with _$BillingAddress {
  const BillingAddress._();

  const factory BillingAddress({
    String? company,
    String? vatId,
    String? street,
    String? plz,
    String? city,
    String? country,
  }) = _BillingAddress;

  factory BillingAddress.fromJson(Map<String, dynamic> json) => _$BillingAddressFromJson(json);

  /// `Firma GmbH · Straße 1, 1100 Wien`
  String get summary => [
    company,
    if ((street ?? '').isNotEmpty) '$street, $plz $city',
  ].whereType<String>().where((part) => part.isNotEmpty).join(' · ');
}

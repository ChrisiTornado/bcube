// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'user.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

_User _$UserFromJson(Map<String, dynamic> json) => _User(
  id: (json['id'] as num).toInt(),
  email: json['email'] as String,
  role: $enumDecode(_$UserRoleEnumMap, json['role']),
  firstName: json['firstName'] as String?,
  lastName: json['lastName'] as String?,
  phone: json['phone'] as String?,
  authProvider: json['authProvider'] as String?,
  termsAccepted: json['termsAccepted'] as bool?,
  street: json['street'] as String?,
  plz: json['plz'] as String?,
  city: json['city'] as String?,
  country: json['country'] as String?,
  profileComplete: json['profileComplete'] as bool?,
  bookingReminders: json['bookingReminders'] as bool? ?? true,
  emailVerified: json['emailVerified'] as bool?,
  pendingEmail: json['pendingEmail'] as String?,
  language: json['language'] as String?,
);

Map<String, dynamic> _$UserToJson(_User instance) => <String, dynamic>{
  'id': instance.id,
  'email': instance.email,
  'role': _$UserRoleEnumMap[instance.role]!,
  'firstName': instance.firstName,
  'lastName': instance.lastName,
  'phone': instance.phone,
  'authProvider': instance.authProvider,
  'termsAccepted': instance.termsAccepted,
  'street': instance.street,
  'plz': instance.plz,
  'city': instance.city,
  'country': instance.country,
  'profileComplete': instance.profileComplete,
  'bookingReminders': instance.bookingReminders,
  'emailVerified': instance.emailVerified,
  'pendingEmail': instance.pendingEmail,
  'language': instance.language,
};

const _$UserRoleEnumMap = {UserRole.user: 'USER', UserRole.admin: 'ADMIN'};

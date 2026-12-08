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
  billingAddress: json['billingAddress'] == null
      ? null
      : BillingAddress.fromJson(json['billingAddress'] as Map<String, dynamic>),
  bookingReminders: json['bookingReminders'] as bool? ?? true,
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
  'billingAddress': instance.billingAddress,
  'bookingReminders': instance.bookingReminders,
};

const _$UserRoleEnumMap = {UserRole.user: 'USER', UserRole.admin: 'ADMIN'};

_BillingAddress _$BillingAddressFromJson(Map<String, dynamic> json) =>
    _BillingAddress(
      company: json['company'] as String?,
      vatId: json['vatId'] as String?,
      street: json['street'] as String?,
      plz: json['plz'] as String?,
      city: json['city'] as String?,
      country: json['country'] as String?,
    );

Map<String, dynamic> _$BillingAddressToJson(_BillingAddress instance) =>
    <String, dynamic>{
      'company': instance.company,
      'vatId': instance.vatId,
      'street': instance.street,
      'plz': instance.plz,
      'city': instance.city,
      'country': instance.country,
    };

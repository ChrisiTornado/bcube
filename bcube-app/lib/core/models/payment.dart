import '../network/api_envelope.dart';
import '../time/calendar_date.dart';
import 'booking.dart';

/// payment-service `PaymentStatus`.
enum PaymentStatus {
  pending('PENDING'),
  requiresPayment('REQUIRES_PAYMENT'),
  requiresCardVerification('REQUIRES_CARD_VERIFICATION'),
  succeeded('SUCCEEDED'),
  failed('FAILED'),
  free('FREE'),
  refunded('REFUNDED'),
  partiallyRefunded('PARTIALLY_REFUNDED'),

  /// The booking expired unpaid or was left in the payment step; nothing was charged.
  cancelled('CANCELLED'),
  unknown('');

  const PaymentStatus(this.json);

  final String json;

  /// Unknown values (a newer backend) are shown neutrally instead of failing the whole list.
  static PaymentStatus fromJson(Object? value) =>
      values.firstWhere((status) => status.json == value && status != unknown, orElse: () => unknown);
}

/// One payment of a booking (`PaymentResponse`), as listed in the payment history.
class Payment {
  const Payment({
    required this.id,
    required this.bookingId,
    required this.status,
    required this.finalAmountCents,
    this.studioName,
    this.bookingDate,
    this.baseAmountCents,
    this.discountAmountCents,
    this.refundedAmountCents,
    this.createdAt,
    this.invoiceNumber,
    this.creditNotes = const [],
  });

  factory Payment.fromJson(Map<String, dynamic> json) => Payment(
    id: (json['id'] as num).toInt(),
    bookingId: (json['bookingId'] as num).toInt(),
    status: PaymentStatus.fromJson(json['status']),
    finalAmountCents: (json['finalAmountCents'] as num?)?.toInt() ?? 0,
    studioName: json['studioName'] as String?,
    bookingDate: json['bookingDate'] is String ? CalendarDate.tryParse(json['bookingDate'] as String) : null,
    baseAmountCents: (json['baseAmountCents'] as num?)?.toInt(),
    discountAmountCents: (json['discountAmountCents'] as num?)?.toInt(),
    refundedAmountCents: (json['refundedAmountCents'] as num?)?.toInt(),
    createdAt: json['createdAt'] == null ? null : parseInstant(json['createdAt']),
    invoiceNumber: json['invoiceNumber'] is String && (json['invoiceNumber'] as String).isNotEmpty
        ? json['invoiceNumber'] as String
        : null,
    creditNotes: [
      for (final note in (json['creditNotes'] as List<Object?>?) ?? const []) CreditNote.fromJson(asJsonMap(note)),
    ],
  );

  final int id;
  final int bookingId;
  final PaymentStatus status;
  final int finalAmountCents;
  final String? studioName;
  final CalendarDate? bookingDate;
  final int? baseAmountCents;
  final int? discountAmountCents;
  final int? refundedAmountCents;
  final DateTime? createdAt;

  /// Set once an invoice exists (paid or free bookings); only then can it be downloaded.
  final String? invoiceNumber;

  bool get hasInvoice => invoiceNumber != null;

  /// One per refund of an invoiced payment (Gutschrift), oldest first.
  final List<CreditNote> creditNotes;

  /// What an admin can still refund: paid and not yet fully refunded (payment-service rules).
  int get refundableCents => status == PaymentStatus.succeeded || status == PaymentStatus.partiallyRefunded
      ? (finalAmountCents - (refundedAmountCents ?? 0)).clamp(0, finalAmountCents)
      : 0;
}

enum DiscountType {
  percentage('PERCENTAGE'),
  fixedAmount('FIXED_AMOUNT'),
  freeHours('FREE_HOURS'),
  unknown('');

  const DiscountType(this.json);

  final String json;

  static DiscountType fromJson(Object? value) =>
      values.firstWhere((type) => type.json == value && type != unknown, orElse: () => unknown);
}

/// A voucher the user can still redeem (`GET /api/payments/vouchers/my-available`).
class Voucher {
  const Voucher({
    required this.id,
    required this.code,
    required this.name,
    required this.discountType,
    this.discountPercentage,
    this.discountAmountCents,
    this.discountHours,
    this.expiresAt,
    this.requiresCardVerification = false,
    this.maxRedemptionsPerUser,
    this.maxRedemptionsTotal,
    this.active = true,
    this.createdAt,
  });

  factory Voucher.fromJson(Map<String, dynamic> json) => Voucher(
    id: (json['id'] as num).toInt(),
    code: json['code'] as String,
    name: (json['name'] as String?) ?? json['code'] as String,
    discountType: DiscountType.fromJson(json['discountType']),
    discountPercentage: (json['discountPercentage'] as num?)?.toInt(),
    discountAmountCents: (json['discountAmountCents'] as num?)?.toInt(),
    discountHours: (json['discountHours'] as num?)?.toDouble(),
    expiresAt: json['expiresAt'] == null ? null : parseInstant(json['expiresAt']),
    requiresCardVerification: json['requiresCardVerification'] as bool? ?? false,
    maxRedemptionsPerUser: (json['maxRedemptionsPerUser'] as num?)?.toInt(),
    maxRedemptionsTotal: (json['maxRedemptionsTotal'] as num?)?.toInt(),
    active: json['active'] as bool? ?? true,
    createdAt: json['createdAt'] == null ? null : parseInstant(json['createdAt']),
  );

  final int id;
  final String code;
  final String name;
  final DiscountType discountType;
  final int? discountPercentage;
  final int? discountAmountCents;
  final double? discountHours;
  final DateTime? expiresAt;

  /// Covers the booking fully but still asks for a card (checked, not charged) against abuse.
  final bool requiresCardVerification;

  /// Admin list only (null elsewhere): limits, state and creation time.
  final int? maxRedemptionsPerUser;
  final int? maxRedemptionsTotal;
  final bool active;
  final DateTime? createdAt;

  bool isExpired(DateTime now) => expiresAt != null && now.isAfter(expiresAt!);
}

/// What a voucher would take off a booking (`POST /api/payments/vouchers/validate`).
class VoucherPreview {
  const VoucherPreview({
    required this.code,
    required this.discountAmountCents,
    required this.baseAmountCents,
    required this.finalAmountCents,
  });

  factory VoucherPreview.fromJson(Map<String, dynamic> json) => VoucherPreview(
    code: json['code'] as String,
    discountAmountCents: (json['discountAmountCents'] as num?)?.toInt() ?? 0,
    baseAmountCents: (json['baseAmountCents'] as num?)?.toInt() ?? 0,
    finalAmountCents: (json['finalAmountCents'] as num?)?.toInt() ?? 0,
  );

  static VoucherPreview fromData(Object? data) => VoucherPreview.fromJson(asJsonMap(data));

  final String code;
  final int discountAmountCents;
  final int baseAmountCents;
  final int finalAmountCents;
}

/// A credit note (Gutschrift) that corrects the invoice by a refund.
class CreditNote {
  const CreditNote({required this.id, required this.number, required this.amountCents});

  factory CreditNote.fromJson(Map<String, dynamic> json) => CreditNote(
    id: (json['id'] as num).toInt(),
    number: json['number'] as String? ?? '',
    amountCents: (json['amountCents'] as num?)?.toInt() ?? 0,
  );

  final int id;
  final String number;
  final int amountCents;
}

/// A card saved at Stripe; [wallet] is e.g. `apple_pay` / `google_pay` when it came from there.
class SavedCard {
  const SavedCard({
    required this.id,
    required this.brand,
    required this.last4,
    required this.expMonth,
    required this.expYear,
    this.wallet,
  });

  factory SavedCard.fromJson(Map<String, dynamic> json) => SavedCard(
    id: json['id'] as String,
    brand: json['brand'] as String? ?? '',
    last4: json['last4'] as String? ?? '',
    expMonth: (json['expMonth'] as num?)?.toInt() ?? 0,
    expYear: (json['expYear'] as num?)?.toInt() ?? 0,
    wallet: json['wallet'] as String?,
  );

  final String id;
  final String brand;
  final String last4;
  final int expMonth;
  final int expYear;
  final String? wallet;

  /// `Visa •••• 4242`
  String get label => '${brand.isEmpty ? 'Karte' : brand[0].toUpperCase() + brand.substring(1)} •••• $last4';

  /// `04/29`
  String get expiry => '${expMonth.toString().padLeft(2, '0')}/${(expYear % 100).toString().padLeft(2, '0')}';
}

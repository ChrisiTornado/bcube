import 'dart:convert';
import 'dart:typed_data';

import 'booking.dart';

enum IncidentStatus {
  open('OPEN'),
  inProgress('IN_PROGRESS'),
  resolved('RESOLVED');

  const IncidentStatus(this.json);

  final String json;

  static IncidentStatus fromJson(Object? value) =>
      values.firstWhere((status) => status.json == value, orElse: () => throw FormatException('status: $value'));
}

/// A problem a customer reported at check-in (or check-out), from booking-service's
/// `IncidentResponse`. [photos] and [previousBooking] are only set in the details.
class Incident {
  const Incident({
    required this.id,
    required this.bookingId,
    required this.studioId,
    required this.studioName,
    required this.userId,
    required this.customerName,
    this.customerEmail,
    this.customerPhone,
    required this.atCheckOut,
    required this.description,
    required this.status,
    this.adminNote,
    required this.createdAt,
    this.resolvedAt,
    this.bookingStart,
    this.bookingEnd,
    this.imageCount = 0,
    this.photos = const [],
    this.previousBooking,
  });

  factory Incident.fromJson(Map<String, dynamic> json) => Incident(
    id: (json['id'] as num).toInt(),
    bookingId: (json['bookingId'] as num).toInt(),
    studioId: (json['studioId'] as num).toInt(),
    studioName: json['studioName'] as String? ?? '',
    userId: (json['userId'] as num).toInt(),
    customerName: json['customerName'] as String? ?? '',
    customerEmail: json['customerEmail'] as String?,
    customerPhone: json['customerPhone'] as String?,
    atCheckOut: json['phase'] == 'CHECK_OUT',
    description: json['description'] as String? ?? '',
    status: IncidentStatus.fromJson(json['status']),
    adminNote: json['adminNote'] as String?,
    createdAt: parseInstant(json['createdAt']),
    resolvedAt: json['resolvedAt'] == null ? null : parseInstant(json['resolvedAt']),
    bookingStart: json['bookingStart'] == null ? null : parseInstant(json['bookingStart']),
    bookingEnd: json['bookingEnd'] == null ? null : parseInstant(json['bookingEnd']),
    imageCount: (json['imageCount'] as num?)?.toInt() ?? 0,
    photos: [for (final url in (json['images'] as List?) ?? const []) _decodeDataUrl(url as String)],
    previousBooking: json['previousBooking'] == null
        ? null
        : PreviousBooking.fromJson(json['previousBooking'] as Map<String, dynamic>),
  );

  final int id;
  final int bookingId;
  final int studioId;
  final String studioName;
  final int userId;
  final String customerName;
  final String? customerEmail;
  final String? customerPhone;

  /// Reported at check-out (else at check-in).
  final bool atCheckOut;
  final String description;
  final IncidentStatus status;
  final String? adminNote;
  final DateTime createdAt;
  final DateTime? resolvedAt;
  final DateTime? bookingStart;
  final DateTime? bookingEnd;
  final int imageCount;

  /// The photos (JPEG/PNG bytes), details only.
  final List<Uint8List> photos;

  /// The booking of the same cube just before; who most likely left the problem.
  final PreviousBooking? previousBooking;

  static Uint8List _decodeDataUrl(String url) {
    final comma = url.indexOf(',');
    return base64Decode(comma >= 0 ? url.substring(comma + 1) : url);
  }
}

class PreviousBooking {
  const PreviousBooking({
    required this.bookingId,
    required this.customerName,
    this.customerEmail,
    required this.start,
    required this.end,
    this.checkedOutAt,
  });

  factory PreviousBooking.fromJson(Map<String, dynamic> json) => PreviousBooking(
    bookingId: (json['bookingId'] as num).toInt(),
    customerName: json['customerName'] as String? ?? '',
    customerEmail: json['customerEmail'] as String?,
    start: parseInstant(json['start']),
    end: parseInstant(json['end']),
    checkedOutAt: json['checkedOutAt'] == null ? null : parseInstant(json['checkedOutAt']),
  );

  final int bookingId;
  final String customerName;
  final String? customerEmail;
  final DateTime start;
  final DateTime end;
  final DateTime? checkedOutAt;
}

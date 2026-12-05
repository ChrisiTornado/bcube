import '../network/api_envelope.dart';
import '../time/calendar_date.dart';
import '../time/vienna_time.dart';
import 'studio.dart';

enum BookingStatus {
  confirmed('CONFIRMED'),
  pending('PENDING'),
  done('DONE'),
  cancelled('CANCELLED'),
  failed('FAILED');

  const BookingStatus(this.json);

  final String json;

  static BookingStatus fromJson(Object? value) =>
      values.firstWhere((status) => status.json == value, orElse: () => throw FormatException('status: $value'));

  /// Statuses that occupy the cube: a new booking may not overlap them. Same set as the web app
  /// (the backend checks only CONFIRMED and PENDING, but a DONE booking is in the past anyway).
  static const blocking = {confirmed, pending, done};

  bool get isBlocking => blocking.contains(this);
}

/// Time range of a booking: a Vienna [date] and two instants. The backend sends `date` as
/// `yyyy-MM-dd` and the times as UTC instants.
mixin BookingTimeRange {
  CalendarDate get date;
  DateTime get start;
  DateTime get end;

  /// `10:00 – 12:30` in Vienna time.
  String get timeLabel => '${ViennaTime.formatTime(start)} – ${ViennaTime.formatTime(end)}';

  Duration get duration => end.difference(start);
}

/// One occupied range of a cube, from the public `GET /api/bookings/studio/{id}/slots`
/// (no booking id or user).
class BookedSlot with BookingTimeRange {
  const BookedSlot({required this.date, required this.start, required this.end, required this.status});

  factory BookedSlot.fromJson(Map<String, dynamic> json) => BookedSlot(
    date: parseLocalDate(json['date']),
    start: parseInstant(json['startTime']),
    end: parseInstant(json['endTime']),
    status: BookingStatus.fromJson(json['status']),
  );

  @override
  final CalendarDate date;
  @override
  final DateTime start;
  @override
  final DateTime end;
  final BookingStatus status;
}

/// `BookingDetailsResponse`: the answer to `POST /api/bookings` and `GET /api/bookings/{id}`.
class BookingDetails with BookingTimeRange {
  const BookingDetails({
    required this.id,
    required this.studio,
    required this.date,
    required this.start,
    required this.end,
    required this.status,
    this.accessCode,
    this.clientSecret,
    this.amountDueCents,
  });

  factory BookingDetails.fromJson(Map<String, dynamic> json) => BookingDetails(
    id: (json['id'] as num).toInt(),
    studio: Studio.fromJson(asJsonMap(json['studio'])),
    date: parseLocalDate(json['date']),
    start: parseInstant(json['startTime']),
    end: parseInstant(json['endTime']),
    status: BookingStatus.fromJson(json['status']),
    accessCode: _nonEmpty(json['accessCode']),
    clientSecret: _nonEmpty(json['clientSecret']),
    amountDueCents: (json['amountDueCents'] as num?)?.toInt(),
  );

  final int id;
  final Studio studio;
  @override
  final CalendarDate date;
  @override
  final DateTime start;
  @override
  final DateTime end;
  final BookingStatus status;

  /// Only for CONFIRMED/DONE bookings: the code for the cube's smart lock.
  final String? accessCode;

  /// Set while money (or a card check) is still owed: the Stripe PaymentIntent/SetupIntent
  /// secret to pay with. Null once the booking is confirmed.
  final String? clientSecret;

  /// What is owed; 0 with a [clientSecret] means card verification only (welcome voucher).
  final int? amountDueCents;

  bool get needsPayment => clientSecret != null;
}

CalendarDate parseLocalDate(Object? value) {
  final date = value is String ? CalendarDate.tryParse(value) : null;
  if (date == null) throw FormatException('date: $value');
  return date;
}

DateTime parseInstant(Object? value) {
  final instant = value is String ? ViennaTime.parseInstant(value) : null;
  if (instant == null) throw FormatException('instant: $value');
  return instant;
}

String? _nonEmpty(Object? value) => value is String && value.isNotEmpty ? value : null;

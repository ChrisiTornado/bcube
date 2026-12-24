import '../network/api_envelope.dart';
import '../time/calendar_date.dart';
import '../time/vienna_time.dart';
import 'studio.dart';
import 'user.dart';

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

/// A booking of the user: `BookingDetailsResponse` (`POST /api/bookings`, `GET /api/bookings/{id}`)
/// or, in lists, `BookingResponse` (no access code or payment fields).
class Booking with BookingTimeRange {
  const Booking({
    required this.id,
    this.studio,
    this.user,
    required this.date,
    required this.start,
    required this.end,
    required this.status,
    this.accessCode,
    this.clientSecret,
    this.amountDueCents,
    this.createdAt,
    this.checkedInAt,
    this.checkedOutAt,
    this.checkInOpensAt,
    this.accessCodeValidFrom,
    this.accessCodeValidUntil,
    this.accessInstructions,
    this.offlineAccessCode,
    this.accessCodePending = false,
    this.accessCodeVisibleFrom,
    this.doorEntryAt,
  });

  factory Booking.fromJson(Map<String, dynamic> json) => Booking(
    id: (json['id'] as num).toInt(),
    studio: json['studio'] == null ? null : Studio.fromJson(asJsonMap(json['studio'])),
    user: json['user'] == null ? null : User.fromJson(asJsonMap(json['user'])),
    date: parseLocalDate(json['date']),
    start: parseInstant(json['startTime']),
    end: parseInstant(json['endTime']),
    status: BookingStatus.fromJson(json['status']),
    accessCode: _nonEmpty(json['accessCode']),
    clientSecret: _nonEmpty(json['clientSecret']),
    amountDueCents: (json['amountDueCents'] as num?)?.toInt(),
    createdAt: json['createdAt'] == null ? null : parseInstant(json['createdAt']),
    checkedInAt: json['checkedInAt'] == null ? null : parseInstant(json['checkedInAt']),
    checkedOutAt: json['checkedOutAt'] == null ? null : parseInstant(json['checkedOutAt']),
    checkInOpensAt: json['checkInOpensAt'] == null ? null : parseInstant(json['checkInOpensAt']),
    accessCodeValidFrom: json['accessCodeValidFrom'] == null ? null : parseInstant(json['accessCodeValidFrom']),
    accessCodeValidUntil: json['accessCodeValidUntil'] == null ? null : parseInstant(json['accessCodeValidUntil']),
    accessInstructions: _nonEmpty(json['accessInstructions']),
    offlineAccessCode: _nonEmpty(json['offlineAccessCode']),
    accessCodePending: json['accessCodePending'] == true,
    accessCodeVisibleFrom: json['accessCodeVisibleFrom'] == null ? null : parseInstant(json['accessCodeVisibleFrom']),
    doorEntryAt: json['doorEntryAt'] == null ? null : parseInstant(json['doorEntryAt']),
  );

  /// The door code to keep on the phone ahead of time, so it works without signal at the door.
  /// Shown only from [accessCodeVisibleFrom] on.
  final String? offlineAccessCode;

  /// Paid, but the door code is not on the lock yet (Nuki unreachable); the server keeps trying.
  final bool accessCodePending;

  /// From when the customer sees the door code (details only).
  final DateTime? accessCodeVisibleFrom;

  /// When the code was first entered at the door (details only).
  final DateTime? doorEntryAt;

  final int id;

  /// Null when the cube has been deleted since.
  final Studio? studio;

  /// Who booked it (admins see it; null when the account was deleted).
  final User? user;
  @override
  final CalendarDate date;
  @override
  final DateTime start;
  @override
  final DateTime end;
  final BookingStatus status;

  /// The code for the cube's smart lock: for the customer only after the check-in (CONFIRMED/DONE
  /// bookings); admins always get it.
  final String? accessCode;

  /// Set while money (or a card check) is still owed: the Stripe PaymentIntent/SetupIntent
  /// secret to pay with. Null once the booking is confirmed.
  final String? clientSecret;

  /// What is owed; 0 with a [clientSecret] means card verification only (welcome voucher).
  final int? amountDueCents;

  final DateTime? createdAt;

  /// Check-in (condition report) and check-out; null until done.
  final DateTime? checkedInAt;
  final DateTime? checkedOutAt;

  /// From when the check-in is possible (details only; lists compute it from the policy).
  final DateTime? checkInOpensAt;

  /// When the lock accepts [accessCode] (from the backend; e.g. later than [start] after a lock change).
  final DateTime? accessCodeValidFrom;
  final DateTime? accessCodeValidUntil;

  /// How to get into the cube (entrance, floor, key box); only on confirmed bookings.
  final String? accessInstructions;

  bool get needsPayment => clientSecret != null;
  bool get isCheckedIn => checkedInAt != null;
  bool get isCheckedOut => checkedOutAt != null;

  Booking withStatus(BookingStatus status) => copyWith(status: status);

  Booking copyWith({BookingStatus? status, String? accessCode, DateTime? checkedInAt, DateTime? checkedOutAt}) =>
      Booking(
        id: id,
        studio: studio,
        user: user,
        date: date,
        start: start,
        end: end,
        status: status ?? this.status,
        accessCode: accessCode ?? this.accessCode,
        clientSecret: clientSecret,
        amountDueCents: amountDueCents,
        createdAt: createdAt,
        checkedInAt: checkedInAt ?? this.checkedInAt,
        checkedOutAt: checkedOutAt ?? this.checkedOutAt,
        checkInOpensAt: checkInOpensAt,
        accessCodeValidFrom: accessCodeValidFrom,
        accessCodeValidUntil: accessCodeValidUntil,
        accessInstructions: accessInstructions,
        offlineAccessCode: offlineAccessCode,
        accessCodePending: accessCodePending,
        accessCodeVisibleFrom: accessCodeVisibleFrom,
        doorEntryAt: doorEntryAt,
      );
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

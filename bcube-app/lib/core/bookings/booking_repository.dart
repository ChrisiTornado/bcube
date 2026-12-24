import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../models/booking.dart';
import '../models/studio.dart';
import '../models/user.dart';
import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';
import '../time/calendar_date.dart';

/// `/api/bookings` (booking-service).
class BookingRepository {
  BookingRepository(this._api);

  final ApiClient _api;

  /// Occupied ranges of a cube, all statuses (filter with [BookingStatus.isBlocking]). Public.
  Future<List<BookedSlot>> getBookedSlots(int studioId) async {
    final envelope = await _api.get(
      '/api/bookings/studio/$studioId/slots',
      authenticated: false,
      decode: (data) => asJsonList(data, BookedSlot.fromJson),
    );
    return envelope.data;
  }

  /// Books [studio] on [date] from [startMinutes] to [endMinutes] (Vienna wall clock).
  ///
  /// Returns the booking and the backend message (`"<Studio> erfolgreich gebucht"`). The booking
  /// is CONFIRMED when nothing is owed; otherwise PENDING with [Booking.clientSecret].
  Future<({Booking booking, String message})> createBooking({
    required User user,
    required Studio studio,
    required CalendarDate date,
    required int startMinutes,
    required int endMinutes,
    String? voucherCode,
  }) async {
    final smartlockId = studio.smartlockId;
    if (smartlockId == null) throw StateError('Studio ${studio.id} has no smart lock');
    final envelope = await _api.post(
      '/api/bookings',
      body: {
        'userID': user.id,
        'studioID': studio.id,
        'smartlockID': smartlockId,
        'date': date.bookingFormat,
        'startTime': formatMinutes(startMinutes),
        'endTime': formatMinutes(endMinutes),
        if (voucherCode != null && voucherCode.trim().isNotEmpty) 'voucherCode': voucherCode.trim(),
      },
      decode: (data) => Booking.fromJson(asJsonMap(data)),
    );
    return (booking: envelope.data, message: envelope.message);
  }

  /// The bookings of [userId] (only at [studioId] if given), latest appointment first, a page
  /// at a time.
  Future<PageResponse<Booking>> getUserBookingsPage({
    required int userId,
    required int page,
    int size = 10,
    int? studioId,
  }) async {
    final envelope = await _api.get(
      '/api/bookings/user/$userId',
      query: {'page': page, 'size': size, 'sortBy': 'startTime', 'sortDirection': 'desc', 'studioId': ?studioId},
      decode: (data) => PageResponse.fromJson(data, Booking.fromJson),
    );
    return envelope.data;
  }

  /// Admin: everyone's bookings (only of [userId] / at [studioId] if given), latest appointment
  /// first.
  Future<PageResponse<Booking>> getAllBookingsPage({
    required int page,
    int size = 10,
    int? userId,
    int? studioId,
  }) async {
    final envelope = await _api.get(
      '/api/bookings',
      query: {
        'page': page,
        'size': size,
        'sortBy': 'startTime',
        'sortDirection': 'desc',
        'userId': ?userId,
        'studioId': ?studioId,
      },
      decode: (data) => PageResponse.fromJson(data, Booking.fromJson),
    );
    return envelope.data;
  }

  /// Admin: every booking, page by page (the admin calendar).
  Future<List<Booking>> getEveryBooking() =>
      fetchAllPages((page, size) => getAllBookingsPage(page: page, size: size), pageSize: 100);

  /// Every booking of [userId], fetched page by page (web: `getAllBookingsByUserId`).
  Future<List<Booking>> getAllUserBookings(int userId) =>
      fetchAllPages((page, size) => getUserBookingsPage(userId: userId, page: page, size: size));

  /// One booking of the signed-in user (or any, for admins).
  Future<Booking> getBooking(int id) async {
    final envelope = await _api.get('/api/bookings/$id', decode: (data) => Booking.fromJson(asJsonMap(data)));
    return envelope.data;
  }

  /// The check-in (the code was entered at the door) or check-out (the time is up) due now, or null.
  Future<DueVisit?> getDueVisit() async {
    final envelope = await _api.get(
      '/api/bookings/visit/pending',
      decode: (data) => data == null ? null : DueVisit.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  /// Check-in with the condition report; the returned booking carries the door code.
  Future<({Booking booking, String message})> checkIn(int id, ConditionReport report) =>
      _visit('/api/bookings/$id/check-in', report);

  /// Check-out (ends the booking) with the condition report.
  Future<({Booking booking, String message})> checkOut(int id, ConditionReport report) =>
      _visit('/api/bookings/$id/check-out', report);

  Future<({Booking booking, String message})> _visit(String path, ConditionReport report) =>
      _sendVisit(path, report.toJson());

  /// A check-in/-out recorded without signal ([report] from [ConditionReport.toJson] with
  /// `reportedAt`), sent once there is signal again.
  Future<({Booking booking, String message})> sendStoredVisit(
    int id, {
    required bool checkOut,
    required Map<String, Object?> report,
  }) => _sendVisit('/api/bookings/$id/${checkOut ? 'check-out' : 'check-in'}', report);

  Future<({Booking booking, String message})> _sendVisit(String path, Map<String, Object?> body) async {
    final envelope = await _api.post(path, body: body, decode: (data) => Booking.fromJson(asJsonMap(data)));
    return (booking: envelope.data, message: envelope.message);
  }

  /// Cancels a booking; returns the backend message (it mentions the refund, if any).
  Future<String> cancelBooking(int id) async {
    final envelope = await _api.delete('/api/bookings/$id', decode: ignoreData);
    return envelope.message;
  }
}

/// A check-in or check-out the signed-in customer has to do now.
class DueVisit {
  const DueVisit({required this.bookingId, required this.checkOut, required this.studioName});

  factory DueVisit.fromJson(Map<String, dynamic> json) => DueVisit(
    bookingId: (json['bookingId'] as num).toInt(),
    checkOut: json['step'] == 'CHECK_OUT',
    studioName: json['studioName'] as String? ?? '',
  );

  final int bookingId;
  final bool checkOut;
  final String studioName;
}

/// "Alles in Ordnung" ([issue] false) or "Problem melden" with a description and photos (JPEG,
/// scaled on the device).
class ConditionReport {
  const ConditionReport.fine() : issue = false, description = null, images = const [];

  const ConditionReport.problem({required String this.description, this.images = const []}) : issue = true;

  final bool issue;
  final String? description;
  final List<Uint8List> images;

  /// [reportedAt]: when it happened, for a report sent later (no signal at the time).
  Map<String, Object?> toJson({DateTime? reportedAt}) => {
    'condition': issue ? 'ISSUE' : 'OK',
    if (issue) 'description': description!.trim(),
    if (issue) 'images': [for (final image in images) base64Encode(image)],
    if (reportedAt != null) 'reportedAt': reportedAt.toUtc().toIso8601String(),
  };
}

/// `HH:mm` for minutes after midnight.
String formatMinutes(int minutes) =>
    '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

final bookingRepositoryProvider = Provider<BookingRepository>((ref) => BookingRepository(ref.watch(apiClientProvider)));

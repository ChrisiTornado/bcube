import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../network/api_client.dart';
import '../network/api_envelope.dart';
import '../network/api_providers.dart';
import '../time/vienna_time.dart';

/// booking-service's booking rules (`GET /api/bookings/rules`, `bcube.booking.rules.*`). The app
/// keeps no copy of them: the picker grid, the preselected range, the booking window and the
/// storno text all come from here.
class BookingPolicy {
  const BookingPolicy({
    required this.slotMinutes,
    required this.defaultStart,
    required this.defaultEnd,
    required this.bookingHorizonMonths,
    required this.fullRefundHoursBefore,
    required this.lateRefundPercent,
    this.noRefundHoursBefore = 24,
    required this.checkInOpensMinutesBefore,
    required this.checkOutGraceMinutes,
    required this.incidentMaxImages,
    required this.reminderMinutesBeforeStart,
    required this.reminderMinutesBeforeEnd,
    required this.bookingLeadMinutes,
    required this.paymentHoldMinutes,
    required this.breakMinutes,
    this.accessCodeOfflineHoursBefore = 12,
  });

  factory BookingPolicy.fromJson(Map<String, dynamic> json) => BookingPolicy(
    slotMinutes: json['slotMinutes'] as int,
    defaultStart: ViennaTime.minutesOfDay(json['defaultStart'] as String)!,
    defaultEnd: ViennaTime.minutesOfDay(json['defaultEnd'] as String)!,
    bookingHorizonMonths: json['bookingHorizonMonths'] as int,
    fullRefundHoursBefore: json['fullRefundHoursBefore'] as int,
    lateRefundPercent: json['lateRefundPercent'] as int,
    noRefundHoursBefore: json['noRefundHoursBefore'] as int? ?? 24,
    checkInOpensMinutesBefore: json['checkInOpensMinutesBefore'] as int,
    checkOutGraceMinutes: json['checkOutGraceMinutes'] as int,
    incidentMaxImages: json['incidentMaxImages'] as int,
    reminderMinutesBeforeStart: json['reminderMinutesBeforeStart'] as int,
    reminderMinutesBeforeEnd: [for (final minutes in json['reminderMinutesBeforeEnd'] as List) minutes as int],
    bookingLeadMinutes: json['bookingLeadMinutes'] as int,
    paymentHoldMinutes: json['paymentHoldMinutes'] as int,
    breakMinutes: json['breakMinutes'] as int,
    accessCodeOfflineHoursBefore: json['accessCodeOfflineHoursBefore'] as int? ?? 12,
  );

  /// Start and end times are multiples of this (minutes after midnight).
  final int slotMinutes;

  /// The range a booking form preselects when it is free, in minutes after midnight.
  final int defaultStart;
  final int defaultEnd;

  /// How many months ahead a cube can be booked.
  final int bookingHorizonMonths;

  /// A storno at least this many hours before the start is refunded in full ...
  final int fullRefundHoursBefore;

  /// ... a later one with this share ...
  final int lateRefundPercent;

  /// ... and one closer to the start than this with nothing.
  final int noRefundHoursBefore;

  /// Check-in (which reveals the door code) opens this long before the start, until the end.
  final int checkInOpensMinutesBefore;

  /// Check-out stays possible this long after the end.
  final int checkOutGraceMinutes;

  /// Photos per incident report.
  final int incidentMaxImages;

  /// Notification before the start (0 = none) and before the end.
  final int reminderMinutesBeforeStart;
  final List<int> reminderMinutesBeforeEnd;

  /// A booking (and its payment) must be made at least this long before the start.
  final int bookingLeadMinutes;

  /// An unpaid booking holds its time this long, then it expires.
  final int paymentHoldMinutes;

  /// Free time before and after every booking of a cube (cleaning, handover).
  /// The app keeps the door code on the phone from this long before the start (no signal at the door).
  final int accessCodeOfflineHoursBefore;

  final int breakMinutes;

  /// The earliest start a booking made at [now] may have.
  DateTime earliestStart(DateTime now) => now.add(Duration(minutes: bookingLeadMinutes));

  DateTime checkInOpensAt(DateTime start) => start.subtract(Duration(minutes: checkInOpensMinutesBefore));
  DateTime checkOutClosesAt(DateTime end) => end.add(Duration(minutes: checkOutGraceMinutes));

  /// The last selectable time of a day (the backend takes `HH:mm` on the booking's date).
  int get lastSlot => 24 * 60 - slotMinutes;

  /// Share of a paid booking starting at [start] that comes back when cancelled at [now].
  int refundPercent(DateTime start, DateTime now) {
    final hours = start.difference(now).inHours;
    if (hours >= fullRefundHoursBefore) return 100;
    return hours >= noRefundHoursBefore ? lateRefundPercent : 0;
  }
}

/// studio-service's studio rules (`GET /api/studios/rules`, `bcube.studio.rules.*`).
class StudioPolicy {
  const StudioPolicy({
    required this.imageCount,
    this.maxEquipment = 60,
    this.maxCapacity = 30,
    this.maxSizeSqm = 500,
    this.maxTextLength = 2000,
    this.equipmentCategories = const [],
  });

  factory StudioPolicy.fromJson(Map<String, dynamic> json) => StudioPolicy(
    imageCount: json['imageCount'] as int,
    maxEquipment: json['maxEquipment'] as int? ?? 60,
    maxCapacity: json['maxCapacity'] as int? ?? 30,
    maxSizeSqm: json['maxSizeSqm'] as int? ?? 500,
    maxTextLength: json['maxTextLength'] as int? ?? 2000,
    equipmentCategories: [
      for (final option in (json['equipmentCategories'] as List? ?? const []))
        (key: (option as Map)['key'] as String, label: option['label'] as String),
    ],
  );

  /// How many images a cube has; the first is the preview.
  final int imageCount;
  final int maxEquipment;
  final int maxCapacity;
  final int maxSizeSqm;

  /// House rules and access instructions.
  final int maxTextLength;

  /// In display order; the label is German.
  final List<({String key, String label})> equipmentCategories;

  String categoryLabel(String key) =>
      equipmentCategories.where((option) => option.key == key).map((option) => option.label).firstOrNull ?? key;
}

/// Both rule sets; public endpoints.
class RulesRepository {
  RulesRepository(this._api);

  final ApiClient _api;

  Future<BookingPolicy> getBookingPolicy() async {
    final envelope = await _api.get(
      '/api/bookings/rules',
      authenticated: false,
      decode: (data) => BookingPolicy.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }

  Future<StudioPolicy> getStudioPolicy() async {
    final envelope = await _api.get(
      '/api/studios/rules',
      authenticated: false,
      decode: (data) => StudioPolicy.fromJson(asJsonMap(data)),
    );
    return envelope.data;
  }
}

final rulesRepositoryProvider = Provider<RulesRepository>((ref) => RulesRepository(ref.watch(apiClientProvider)));

/// Loaded once per app run (they change with a backend deploy, not while the app is open).
final bookingPolicyProvider = FutureProvider<BookingPolicy>(
  (ref) => ref.watch(rulesRepositoryProvider).getBookingPolicy(),
);

final studioPolicyProvider = FutureProvider<StudioPolicy>(
  (ref) => ref.watch(rulesRepositoryProvider).getStudioPolicy(),
);

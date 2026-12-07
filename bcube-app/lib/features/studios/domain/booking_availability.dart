import '../../../core/models/booking.dart';
import '../../../core/rules/rules.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/vienna_time.dart';

/// Why a chosen time range cannot be booked.
enum BookingRangeProblem { dayInPast, beyondHorizon, fullyBooked, endNotAfterStart, startTooSoon, overlap }

/// Which times of a cube are free, from its occupied slots. Port of the iOS
/// `StudioDetailViewModel` / web `booking-time-picker` rules:
///
/// - times lie on the backend's slot grid ([BookingPolicy.slotMinutes], 15 by default) within
///   one Vienna day, up to [BookingPolicy.lastSlot] (the backend takes `HH:mm` on the booking's
///   date, so a booking cannot run past midnight);
/// - days lie within the booking window ([BookingPolicy.bookingHorizonMonths]);
/// - a range must start at least [BookingPolicy.bookingLeadMinutes] from now and end after it
///   starts;
/// - it may not overlap a blocking booking ([BookingStatus.blocking]) or the break of
///   [BookingPolicy.breakMinutes] before and after it: with a 15-minute break, 10:00–12:00 blocks
///   09:45–12:15, so the next booking can start at 12:15.
///
/// All methods take `now` so they are deterministic in tests.
class BookingAvailability {
  BookingAvailability(Iterable<BookedSlot> slots, this.policy)
    : _byDay = _group(slots, policy.breakMinutes),
      allSlots = [for (var minutes = 0; minutes <= policy.lastSlot; minutes += policy.slotMinutes) minutes];

  final BookingPolicy policy;

  /// Every selectable time: 0, 15, ..., 23:45 with the default grid.
  final List<int> allSlots;

  int get lastSlot => policy.lastSlot;
  int get defaultStart => policy.defaultStart;
  int get defaultEnd => policy.defaultEnd;

  /// The last day that can be booked from [now] on.
  CalendarDate lastBookableDay(DateTime now) => CalendarDate.ofInstant(now).plusMonths(policy.bookingHorizonMonths);

  final Map<CalendarDate, List<_Range>> _byDay;

  static Map<CalendarDate, List<_Range>> _group(Iterable<BookedSlot> slots, int breakMinutes) {
    final byDay = <CalendarDate, List<_Range>>{};
    for (final slot in slots.where((slot) => slot.status.isBlocking)) {
      final range = _Range.of(slot, breakMinutes);
      if (range != null) (byDay[slot.date] ??= []).add(range);
    }
    for (final ranges in byDay.values) {
      ranges.sort((a, b) => a.start.compareTo(b.start));
    }
    return byDay;
  }

  /// Days with at least one blocking booking (calendar markers).
  Set<CalendarDate> get daysWithBookings => _byDay.keys.toSet();

  /// The blocking bookings of [day], sorted by start.
  List<BookedSlot> bookingsOn(CalendarDate day) => [for (final range in _byDay[day] ?? const <_Range>[]) range.slot];

  /// The times of [day] that cannot be booked because of bookings and their breaks, in minutes
  /// after midnight, sorted, touching or overlapping ones merged.
  List<({int start, int end})> blockedOn(CalendarDate day) {
    final merged = <({int start, int end})>[];
    for (final range in _byDay[day] ?? const <_Range>[]) {
      if (merged.isNotEmpty && range.start <= merged.last.end) {
        final last = merged.removeLast();
        merged.add((start: last.start, end: range.end > last.end ? range.end : last.end));
      } else {
        merged.add((start: range.start, end: range.end));
      }
    }
    return merged;
  }

  /// Valid end times for a range starting at [start] on [day].
  List<int> endSlotsFor(CalendarDate day, int start, {required DateTime now}) {
    if (!_startsInTime(day, start, now)) return const [];
    final ranges = _byDay[day] ?? const <_Range>[];
    // The first booking that starts at or after [start] caps the range; one that contains
    // [start] blocks it entirely.
    var limit = lastSlot;
    for (final range in ranges) {
      if (range.start <= start && range.end > start) return const [];
      if (range.start >= start && range.start < limit) limit = range.start;
    }
    return [
      for (final end in allSlots)
        if (end > start && end <= limit) end,
    ];
  }

  /// Start times on [day] that leave at least one valid end time.
  List<int> startSlotsFor(CalendarDate day, {required DateTime now}) => [
    for (final start in allSlots)
      if (endSlotsFor(day, start, now: now).isNotEmpty) start,
  ];

  /// No range can be booked on [day] any more (all taken, or the rest of today is).
  bool isFullyBooked(CalendarDate day, {required DateTime now}) => startSlotsFor(day, now: now).isEmpty;

  /// Whether [day] can be picked at all: not in the past, within the booking window and not
  /// fully booked.
  bool isSelectable(CalendarDate day, {required DateTime now}) =>
      !day.isBefore(CalendarDate.ofInstant(now)) && !day.isAfter(lastBookableDay(now)) && !isFullyBooked(day, now: now);

  /// The first problem with booking [start]–[end] on [day], or null if it can be booked.
  BookingRangeProblem? problemWith(CalendarDate day, int start, int end, {required DateTime now}) {
    if (day.isBefore(CalendarDate.ofInstant(now))) return BookingRangeProblem.dayInPast;
    if (day.isAfter(lastBookableDay(now))) return BookingRangeProblem.beyondHorizon;
    if (isFullyBooked(day, now: now)) return BookingRangeProblem.fullyBooked;
    if (end <= start) return BookingRangeProblem.endNotAfterStart;
    if (!_startsInTime(day, start, now)) return BookingRangeProblem.startTooSoon;
    final overlaps = (_byDay[day] ?? const <_Range>[]).any((range) => range.start < end && start < range.end);
    if (overlaps) return BookingRangeProblem.overlap;
    return null;
  }

  /// A sensible range to preselect on [day]: the policy's default (12:00–15:00) when free.
  /// Otherwise the longest range up to three hours, and among equally long ones the one
  /// starting closest to 12:00 (later wins a tie) - not 00:00 just because it is free first.
  ({int start, int end})? suggestedRange(CalendarDate day, {required DateTime now}) {
    if (problemWith(day, defaultStart, defaultEnd, now: now) == null) return (start: defaultStart, end: defaultEnd);
    final maxMinutes = defaultEnd - defaultStart;
    ({int start, int end})? best;
    for (final start in startSlotsFor(day, now: now)) {
      final end = endSlotsFor(day, start, now: now).lastWhere((end) => end - start <= maxMinutes);
      final candidate = (start: start, end: end);
      if (best == null || _better(candidate, best)) best = candidate;
    }
    return best;
  }

  bool _better(({int start, int end}) a, ({int start, int end}) b) {
    final length = (a.end - a.start).compareTo(b.end - b.start);
    if (length != 0) return length > 0;
    return (a.start - defaultStart).abs() <= (b.start - defaultStart).abs();
  }

  bool _startsInTime(CalendarDate day, int start, DateTime now) =>
      !day.atMinutes(start).isBefore(policy.earliestStart(now));
}

/// A blocking booking with its breaks, as minutes of its Vienna day.
class _Range {
  _Range(this.slot, this.start, this.end);

  final BookedSlot slot;

  /// The booking's start minus the break, and its end plus the break, within the day.
  final int start;
  final int end;

  static _Range? of(BookedSlot slot, int breakMinutes) {
    final start = _minutesOn(slot.date, slot.start);
    final end = _minutesOn(slot.date, slot.end);
    if (start == null || end == null || end <= start) return null;
    return _Range(slot, (start - breakMinutes).clamp(0, 24 * 60), (end + breakMinutes).clamp(0, 24 * 60));
  }

  /// Minutes after midnight of [day]; instants before or after that day clamp to 0 / 24:00.
  static int? _minutesOn(CalendarDate day, DateTime instant) {
    final dayOfInstant = CalendarDate.ofInstant(instant);
    if (dayOfInstant.isBefore(day)) return 0;
    if (dayOfInstant.isAfter(day)) return 24 * 60;
    // Wall-clock minutes, not the time since midnight: they differ on DST change days.
    final vienna = ViennaTime.inVienna(instant);
    return vienna.hour * 60 + vienna.minute;
  }
}

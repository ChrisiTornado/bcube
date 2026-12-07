import 'package:app/core/models/booking.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/features/studios/domain/booking_availability.dart';
import 'package:app/core/rules/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';
import '../../helpers/pump_app.dart';

void main() {
  setUpAll(initAppForTests);

  final day = CalendarDate(2026, 12, 10);
  // Two days before [day], so time-of-day never matters unless a test says so.
  late final now = CalendarDate(2026, 12, 8).atMinutes(9 * 60);

  BookedSlot slot(CalendarDate date, String from, String to, [BookingStatus status = BookingStatus.confirmed]) {
    int m(String hhmm) => int.parse(hhmm.substring(0, 2)) * 60 + int.parse(hhmm.substring(3));
    return BookedSlot(date: date, start: date.atMinutes(m(from)), end: date.atMinutes(m(to)), status: status);
  }

  // The grid logic on its own: no cut-off before the start, no break between bookings.
  const plain = BookingPolicy(
    slotMinutes: 15,
    defaultStart: 12 * 60,
    defaultEnd: 15 * 60,
    bookingHorizonMonths: 12,
    fullRefundHoursBefore: 24,
    lateRefundPercent: 50,
    checkInOpensMinutesBefore: 15,
    checkOutGraceMinutes: 60,
    incidentMaxImages: 3,
    reminderMinutesBeforeStart: 60,
    reminderMinutesBeforeEnd: [30, 15, 5],
    bookingLeadMinutes: 0,
    paymentHoldMinutes: 15,
    breakMinutes: 0,
  );

  String hhmm(int minutes) =>
      '${(minutes ~/ 60).toString().padLeft(2, '0')}:${(minutes % 60).toString().padLeft(2, '0')}';

  test('a free day: every quarter hour, 12:00–15:00 suggested', () {
    final availability = BookingAvailability([], plain);
    expect(BookingAvailability([], plain).allSlots, hasLength(96));
    expect(availability.startSlotsFor(day, now: now), hasLength(95), reason: '23:45 has no end after it');
    expect(availability.endSlotsFor(day, 23 * 60 + 30, now: now).map(hhmm), ['23:45']);
    expect(availability.suggestedRange(day, now: now), (start: 12 * 60, end: 15 * 60));
    expect(availability.problemWith(day, 12 * 60, 15 * 60, now: now), isNull);
  });

  test('only blocking statuses occupy the cube', () {
    final availability = BookingAvailability([
      slot(day, '10:00', '12:00', BookingStatus.cancelled),
      slot(day, '10:00', '12:00', BookingStatus.failed),
      slot(day, '13:00', '14:00', BookingStatus.pending),
      slot(day, '16:00', '17:00', BookingStatus.done),
    ], plain);
    expect(availability.bookingsOn(day).map((s) => s.status), [BookingStatus.pending, BookingStatus.done]);
    expect(availability.problemWith(day, 10 * 60, 12 * 60, now: now), isNull);
    expect(availability.problemWith(day, 13 * 60, 14 * 60, now: now), BookingRangeProblem.overlap);
    expect(availability.problemWith(day, 16 * 60 + 30, 18 * 60, now: now), BookingRangeProblem.overlap);
  });

  test('ranges may touch a booking but not overlap it', () {
    final availability = BookingAvailability([slot(day, '12:00', '14:00')], plain);
    expect(availability.problemWith(day, 10 * 60, 12 * 60, now: now), isNull);
    expect(availability.problemWith(day, 14 * 60, 15 * 60, now: now), isNull);
    expect(availability.problemWith(day, 11 * 60, 12 * 60 + 15, now: now), BookingRangeProblem.overlap);
    expect(availability.problemWith(day, 10 * 60, 16 * 60, now: now), BookingRangeProblem.overlap, reason: 'around');
  });

  test('end times stop at the next booking; starts inside a booking have none', () {
    final availability = BookingAvailability([slot(day, '12:00', '14:00'), slot(day, '18:00', '19:00')], plain);
    expect(availability.endSlotsFor(day, 11 * 60, now: now).map(hhmm), ['11:15', '11:30', '11:45', '12:00']);
    expect(availability.endSlotsFor(day, 12 * 60, now: now), isEmpty);
    expect(availability.endSlotsFor(day, 13 * 60 + 45, now: now), isEmpty);
    expect(availability.endSlotsFor(day, 14 * 60, now: now).last, 18 * 60);
    expect(availability.startSlotsFor(day, now: now), isNot(contains(12 * 60)));
    expect(availability.startSlotsFor(day, now: now), contains(14 * 60));
  });

  test('12:00–15:00 taken: suggests the longest range up to three hours, closest to noon', () {
    final availability = BookingAvailability([slot(day, '00:00', '13:00')], plain);
    expect(availability.suggestedRange(day, now: now), (start: 13 * 60, end: 16 * 60));

    final afternoon = BookingAvailability([slot(day, '12:00', '14:00')], plain);
    expect(afternoon.suggestedRange(day, now: now), (start: 14 * 60, end: 17 * 60), reason: 'not 00:00');

    final morning = BookingAvailability([slot(day, '11:00', '23:45')], plain);
    expect(morning.suggestedRange(day, now: now), (start: 8 * 60, end: 11 * 60));

    final tight = BookingAvailability([slot(day, '00:00', '20:00'), slot(day, '20:30', '23:45')], plain);
    expect(tight.suggestedRange(day, now: now), (start: 20 * 60, end: 20 * 60 + 30));
  });

  test('fully booked days', () {
    final full = BookingAvailability([slot(day, '00:00', '23:45')], plain);
    expect(full.isFullyBooked(day, now: now), isTrue);
    expect(full.isSelectable(day, now: now), isFalse);
    expect(full.suggestedRange(day, now: now), isNull);
    expect(full.problemWith(day, 10 * 60, 11 * 60, now: now), BookingRangeProblem.fullyBooked);
    expect(full.daysWithBookings, {day});

    final gap = BookingAvailability([slot(day, '00:00', '10:00'), slot(day, '10:15', '23:45')], plain);
    expect(gap.isFullyBooked(day, now: now), isFalse, reason: 'a quarter hour is enough');
  });

  test('today: starts from 60 minutes ahead; past days are not selectable', () {
    final today = CalendarDate(2026, 12, 8);
    final availability = BookingAvailability([], testBookingPolicy);
    expect(availability.startSlotsFor(today, now: now).first, 10 * 60, reason: 'now is 09:00, 60 minutes ahead');
    expect(availability.problemWith(today, 9 * 60 + 45, 11 * 60, now: now), BookingRangeProblem.startTooSoon);
    expect(availability.problemWith(today, 10 * 60, 11 * 60, now: now), isNull);
    expect(availability.problemWith(today.addDays(-1), 12 * 60, 13 * 60, now: now), BookingRangeProblem.dayInPast);
    expect(availability.isSelectable(today.addDays(-1), now: now), isFalse);

    final lateEvening = today.atMinutes(23 * 60 + 40);
    expect(availability.isFullyBooked(today, now: lateEvening), isTrue, reason: 'nothing left today');
    expect(availability.suggestedRange(today, now: lateEvening), isNull);
  });

  test('end must be after start', () {
    final availability = BookingAvailability([], plain);
    expect(availability.problemWith(day, 12 * 60, 12 * 60, now: now), BookingRangeProblem.endNotAfterStart);
    expect(availability.problemWith(day, 13 * 60, 12 * 60, now: now), BookingRangeProblem.endNotAfterStart);
  });

  test('DST: wall-clock times on the change days', () {
    // 2026-03-29: clocks jump 02:00 -> 03:00 in Vienna. 2026-10-25: 03:00 -> 02:00.
    final spring = CalendarDate(2026, 3, 29);
    final autumn = CalendarDate(2026, 10, 25);
    final springNow = CalendarDate(2026, 3, 1).atMinutes(0);
    final availability = BookingAvailability([slot(spring, '04:00', '06:00'), slot(autumn, '04:00', '06:00')], plain);
    expect(availability.bookingsOn(spring).single.timeLabel, '04:00 – 06:00');
    expect(availability.problemWith(spring, 5 * 60, 7 * 60, now: springNow), BookingRangeProblem.overlap);
    expect(availability.problemWith(spring, 6 * 60, 7 * 60, now: springNow), isNull);
    expect(availability.problemWith(autumn, 5 * 60, 7 * 60, now: springNow), BookingRangeProblem.overlap);
    expect(availability.problemWith(autumn, 6 * 60, 7 * 60, now: springNow), isNull);
  });

  test('a booking that runs past midnight blocks the rest of its day', () {
    final availability = BookingAvailability([
      BookedSlot(
        date: day,
        start: day.atMinutes(22 * 60),
        end: day.addDays(1).atMinutes(60),
        status: BookingStatus.confirmed,
      ),
    ], plain);
    expect(availability.problemWith(day, 23 * 60, 23 * 60 + 45, now: now), BookingRangeProblem.overlap);
    expect(availability.endSlotsFor(day, 21 * 60, now: now).last, 22 * 60);
  });

  test('days beyond the booking window (policy) cannot be picked', () {
    final now = CalendarDate(2026, 1, 31).atMinutes(9 * 60);
    final availability = BookingAvailability([], plain);
    expect(availability.lastBookableDay(now), CalendarDate(2027, 1, 31));
    expect(availability.isSelectable(CalendarDate(2027, 1, 31), now: now), isTrue);
    expect(availability.isSelectable(CalendarDate(2027, 2, 1), now: now), isFalse);
    expect(availability.problemWith(CalendarDate(2027, 2, 1), 720, 780, now: now), BookingRangeProblem.beyondHorizon);
    // Month ends clamp like Java's plusMonths.
    expect(CalendarDate(2026, 1, 31).plusMonths(1), CalendarDate(2026, 2, 28));
  });

  test('the slot grid comes from the policy', () {
    const halfHours = BookingPolicy(
      slotMinutes: 30,
      defaultStart: 600,
      defaultEnd: 720,
      bookingHorizonMonths: 12,
      fullRefundHoursBefore: 24,
      lateRefundPercent: 50,
      checkInOpensMinutesBefore: 15,
      checkOutGraceMinutes: 60,
      incidentMaxImages: 3,
      reminderMinutesBeforeStart: 60,
      reminderMinutesBeforeEnd: [30, 15, 5],
      bookingLeadMinutes: 60,
      paymentHoldMinutes: 15,
      breakMinutes: 15,
    );
    final availability = BookingAvailability([], halfHours);
    expect(availability.allSlots.take(3), [0, 30, 60]);
    expect(availability.allSlots.last, 23 * 60 + 30);
    final day = CalendarDate(2026, 12, 10);
    expect(availability.suggestedRange(day, now: CalendarDate(2026, 12, 8).atMinutes(0)), (start: 600, end: 720));
  });

  test('a break keeps the time before and after a booking free', () {
    final availability = BookingAvailability([slot(day, '12:00', '14:00')], testBookingPolicy);
    expect(availability.blockedOn(day), [(start: 11 * 60 + 45, end: 14 * 60 + 15)]);
    expect(availability.problemWith(day, 10 * 60, 12 * 60, now: now), BookingRangeProblem.overlap);
    expect(availability.problemWith(day, 10 * 60, 11 * 60 + 45, now: now), isNull);
    expect(availability.problemWith(day, 14 * 60, 15 * 60, now: now), BookingRangeProblem.overlap);
    expect(availability.problemWith(day, 14 * 60 + 15, 15 * 60, now: now), isNull);
    expect(availability.endSlotsFor(day, 11 * 60, now: now).map(hhmm), ['11:15', '11:30', '11:45']);
    expect(availability.endSlotsFor(day, 14 * 60, now: now), isEmpty);
  });

  test('blocked times of bookings closer than two breaks merge', () {
    final availability = BookingAvailability([
      slot(day, '10:00', '11:00'),
      slot(day, '11:15', '12:00'),
      slot(day, '15:00', '16:00'),
    ], testBookingPolicy);
    expect(availability.blockedOn(day), [
      (start: 9 * 60 + 45, end: 12 * 60 + 15),
      (start: 14 * 60 + 45, end: 16 * 60 + 15),
    ]);
  });
}

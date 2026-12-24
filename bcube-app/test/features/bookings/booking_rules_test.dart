import 'package:app/core/models/booking.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/features/bookings/domain/booking_rules.dart';
import 'package:app/core/rules/rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

import '../../helpers/fakes.dart';

void main() {
  setUpAll(initAppForTests);

  final day = CalendarDate(2026, 12, 10);
  Booking booking(BookingStatus status, {String? code = '1234'}) => Booking(
    id: 1,
    date: day,
    start: day.atMinutes(12 * 60),
    end: day.atMinutes(15 * 60),
    status: status,
    accessCode: code,
  );
  DateTime hoursBefore(int hours) => day.atMinutes(12 * 60).subtract(Duration(hours: hours));

  test('cancellable until the start, only while confirmed or pending', () {
    expect(BookingRules.canCancel(booking(BookingStatus.confirmed), hoursBefore(1)), isTrue);
    expect(BookingRules.canCancel(booking(BookingStatus.pending), hoursBefore(1)), isTrue);
    expect(BookingRules.canCancel(booking(BookingStatus.confirmed), hoursBefore(0)), isFalse, reason: 'started');
    for (final status in [BookingStatus.done, BookingStatus.cancelled, BookingStatus.failed]) {
      expect(BookingRules.canCancel(booking(status), hoursBefore(48)), isFalse, reason: '$status');
    }
  });

  test('refund (from the backend policy): 100 % from 48 h before (whole hours, like the backend), 50 % from 24 h', () {
    int refund(DateTime now) => testBookingPolicy.refundPercent(booking(BookingStatus.confirmed).start, now);
    expect(refund(hoursBefore(48)), 100);
    expect(refund(hoursBefore(48).add(const Duration(minutes: 1))), 50);
    expect(refund(hoursBefore(24)), 50);
    expect(refund(hoursBefore(24).add(const Duration(minutes: 1))), 0);
    // Another configuration.
    const strict = BookingPolicy(
      slotMinutes: 30,
      defaultStart: 600,
      defaultEnd: 720,
      bookingHorizonMonths: 6,
      fullRefundHoursBefore: 48,
      lateRefundPercent: 25,
      checkInOpensMinutesBefore: 15,
      checkOutGraceMinutes: 60,
      incidentMaxImages: 3,
      reminderMinutesBeforeStart: 60,
      reminderMinutesBeforeEnd: [30, 15, 5],
      bookingLeadMinutes: 60,
      paymentHoldMinutes: 15,
      breakMinutes: 15,
    );
    expect(strict.refundPercent(booking(BookingStatus.confirmed).start, hoursBefore(30)), 25);
    expect(strict.lastSlot, 23 * 60 + 30);
  });

  test('policy JSON as booking-service sends it', () {
    final policy = BookingPolicy.fromJson({
      'slotMinutes': 15,
      'defaultStart': '12:00',
      'defaultEnd': '15:00',
      'bookingHorizonMonths': 12,
      'fullRefundHoursBefore': 24,
      'lateRefundPercent': 50,
      'checkInOpensMinutesBefore': 15,
      'checkOutGraceMinutes': 60,
      'incidentMaxImages': 3,
      'reminderMinutesBeforeStart': 60,
      'reminderMinutesBeforeEnd': [30, 15, 5],
      'bookingLeadMinutes': 60,
      'paymentHoldMinutes': 15,
      'breakMinutes': 15,
    });
    expect((policy.defaultStart, policy.defaultEnd, policy.lastSlot), (720, 900, 23 * 60 + 45));
    expect(policy.reminderMinutesBeforeEnd, [30, 15, 5]);
    final start = DateTime.utc(2026, 12, 10, 11);
    expect(policy.checkInOpensAt(start), DateTime.utc(2026, 12, 10, 10, 45));
    expect(policy.checkOutClosesAt(start), DateTime.utc(2026, 12, 10, 12));
  });

  test('access code only for confirmed or done bookings that have one', () {
    expect(BookingRules.showsAccessCode(booking(BookingStatus.confirmed)), isTrue);
    expect(BookingRules.showsAccessCode(booking(BookingStatus.done)), isTrue);
    expect(BookingRules.showsAccessCode(booking(BookingStatus.cancelled)), isFalse);
    expect(BookingRules.showsAccessCode(booking(BookingStatus.confirmed, code: null)), isFalse);
  });
}

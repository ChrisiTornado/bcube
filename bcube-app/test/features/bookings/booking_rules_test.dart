import 'package:app/core/models/booking.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/features/bookings/domain/booking_rules.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/pump_app.dart';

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

  test('refund: 100 % from 24 h before (whole hours, like the backend), else 50 %', () {
    expect(BookingRules.refundPercent(booking(BookingStatus.confirmed), hoursBefore(24)), 100);
    expect(
      BookingRules.refundPercent(booking(BookingStatus.confirmed), hoursBefore(24).add(const Duration(minutes: 1))),
      50,
    );
    expect(BookingRules.refundPercent(booking(BookingStatus.confirmed), hoursBefore(2)), 50);
  });

  test('access code only for confirmed or done bookings that have one', () {
    expect(BookingRules.showsAccessCode(booking(BookingStatus.confirmed)), isTrue);
    expect(BookingRules.showsAccessCode(booking(BookingStatus.done)), isTrue);
    expect(BookingRules.showsAccessCode(booking(BookingStatus.cancelled)), isFalse);
    expect(BookingRules.showsAccessCode(booking(BookingStatus.confirmed, code: null)), isFalse);
  });
}

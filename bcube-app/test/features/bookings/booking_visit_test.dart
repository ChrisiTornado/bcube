import 'package:app/core/models/booking.dart';
import 'package:app/core/time/calendar_date.dart';
import 'package:app/features/bookings/domain/booking_visit.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/fakes.dart';

void main() {
  final start = DateTime.utc(2026, 12, 10, 11);
  final end = start.add(const Duration(hours: 2));
  Booking booking({BookingStatus status = BookingStatus.confirmed, DateTime? checkedIn, DateTime? checkedOut}) =>
      Booking(
        id: 1,
        date: CalendarDate(2026, 12, 10),
        start: start,
        end: end,
        status: status,
        checkedInAt: checkedIn,
        checkedOutAt: checkedOut,
      );
  VisitStage at(Booking booking, DateTime now) => visitStage(booking, testBookingPolicy, now);

  test('check-in opens 15 minutes before the start and closes at the end', () {
    expect(at(booking(), start.subtract(const Duration(minutes: 16))), VisitStage.upcoming);
    expect(at(booking(), start.subtract(const Duration(minutes: 15))), VisitStage.checkIn);
    expect(at(booking(), end.subtract(const Duration(minutes: 1))), VisitStage.checkIn);
    expect(at(booking(), end), VisitStage.none, reason: 'over without a check-in');
  });

  test('after the check-in: check-out until an hour after the end', () {
    final checkedIn = booking(checkedIn: start);
    expect(at(checkedIn, start), VisitStage.inSession);
    expect(
      at(booking(status: BookingStatus.done, checkedIn: start), end.add(const Duration(minutes: 59))),
      VisitStage.inSession,
    );
    expect(at(checkedIn, end.add(const Duration(minutes: 61))), VisitStage.finished);
    expect(at(booking(checkedIn: start, checkedOut: start), start), VisitStage.finished);
  });

  test('pending, cancelled or failed bookings have no visit', () {
    for (final status in [BookingStatus.pending, BookingStatus.cancelled, BookingStatus.failed]) {
      expect(at(booking(status: status), start), VisitStage.none, reason: status.name);
    }
  });
}

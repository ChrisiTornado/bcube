import '../../../core/models/booking.dart';
import '../../../core/rules/rules.dart';

/// Where a customer is with a booking's check-in and check-out (same rules as booking-service's
/// BookingVisitService; the backend checks them again).
enum VisitStage {
  /// Nothing to do: not confirmed (pending, cancelled, failed) or over without a check-in.
  none,

  /// Confirmed, but the check-in has not opened yet.
  upcoming,

  /// The check-in is open (from [BookingPolicy.checkInOpensAt] until the end).
  checkIn,

  /// Checked in; check-out possible until [BookingPolicy.checkOutClosesAt].
  inSession,

  /// Checked in, and either checked out or past the check-out window.
  finished,
}

VisitStage visitStage(Booking booking, BookingPolicy policy, DateTime now) {
  if (booking.isCheckedIn) {
    if (booking.isCheckedOut || now.isAfter(policy.checkOutClosesAt(booking.end))) return VisitStage.finished;
    return booking.status == BookingStatus.confirmed || booking.status == BookingStatus.done
        ? VisitStage.inSession
        : VisitStage.finished;
  }
  if (booking.status != BookingStatus.confirmed || !now.isBefore(booking.end)) return VisitStage.none;
  return now.isBefore(policy.checkInOpensAt(booking.start)) ? VisitStage.upcoming : VisitStage.checkIn;
}

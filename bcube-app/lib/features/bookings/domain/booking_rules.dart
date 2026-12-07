import '../../../core/models/booking.dart';
import '../../../core/rules/rules.dart';

/// When a booking can be cancelled and shows its code (the refund share is in [BookingPolicy]).
abstract final class BookingRules {
  /// A booking can be cancelled until it starts and before the check-in (which hands out the
  /// door code); cancelled, failed and finished ones are final.
  static bool canCancel(Booking booking, DateTime now) =>
      (booking.status == BookingStatus.confirmed || booking.status == BookingStatus.pending) &&
      !booking.isCheckedIn &&
      now.isBefore(booking.start);

  /// The smart-lock code is only valid for bookings that will (or did) take place.
  static bool showsAccessCode(Booking booking) =>
      booking.accessCode != null && (booking.status == BookingStatus.confirmed || booking.status == BookingStatus.done);
}

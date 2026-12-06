import '../../../core/models/booking.dart';

/// booking-service's storno rules, so the app only offers what the backend accepts.
abstract final class BookingRules {
  /// A booking can be cancelled until it starts; cancelled, failed and finished ones are final.
  static bool canCancel(Booking booking, DateTime now) =>
      (booking.status == BookingStatus.confirmed || booking.status == BookingStatus.pending) &&
      now.isBefore(booking.start);

  /// Share of a paid booking that comes back when it is cancelled at [now]: everything at least
  /// 24 hours before the start, half after that (`refundIfPaid` in booking-service).
  static int refundPercent(Booking booking, DateTime now) => booking.start.difference(now).inHours >= 24 ? 100 : 50;

  /// The smart-lock code is only valid for bookings that will (or did) take place.
  static bool showsAccessCode(Booking booking) =>
      booking.accessCode != null && (booking.status == BookingStatus.confirmed || booking.status == BookingStatus.done);
}

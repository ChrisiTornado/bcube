import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/models/payment.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../core/session/session_controller.dart';
import '../../../shared/paging/page_index.dart';

const bookingsPageSize = 10;

final bookingsPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);

/// The signed-in user's bookings, latest appointment first. Invalidate after booking or
/// cancelling.
final bookingsPageProvider = FutureProvider<PageResponse<Booking>>((ref) async {
  final userId = ref.watch(sessionControllerProvider.select((session) => session.value?.user.id));
  if (userId == null) return const PageResponse(content: [], totalPages: 0);
  final page = ref.watch(bookingsPageIndexProvider);
  return ref.watch(bookingRepositoryProvider).getUserBookingsPage(userId: userId, page: page, size: bookingsPageSize);
});

/// One booking with its access code.
final bookingProvider = FutureProvider.autoDispose.family<Booking, int>(
  (ref, id) => ref.watch(bookingRepositoryProvider).getBooking(id),
);

/// The payment of a booking (price, invoice), or null. A failed lookup only hides the payment
/// part of the details, so it gives null too.
final bookingPaymentProvider = FutureProvider.autoDispose.family<Payment?, int>((ref, bookingId) async {
  try {
    return await ref.watch(paymentRepositoryProvider).getPaymentForBooking(bookingId);
  } on Exception {
    return null;
  }
});

/// Reloads everything that shows bookings (list, details, a cube's free times).
void refreshBookings(WidgetRef ref) {
  ref.invalidate(bookingsPageProvider);
  ref.invalidate(bookingProvider);
  ref.invalidate(bookingPaymentProvider);
}

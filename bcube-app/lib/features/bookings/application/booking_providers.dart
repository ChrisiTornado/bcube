import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/admin/admin_user_repository.dart';
import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/booking.dart';
import '../../../core/models/payment.dart';
import '../../../core/models/studio.dart';
import '../../../core/studios/studio_repository.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/payments/payment_repository.dart';
import '../../../core/session/session_controller.dart';
import '../../../shared/paging/page_index.dart';

const bookingsPageSize = 10;

final bookingsPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);

/// The cube the bookings list is limited to, or null for all (web: studio filter).
class BookingsStudioFilter extends Notifier<int?> {
  @override
  int? build() => null;

  void select(int? studioId) {
    state = studioId;
    ref.read(bookingsPageIndexProvider.notifier).goTo(0);
  }
}

final bookingsStudioFilterProvider = NotifierProvider<BookingsStudioFilter, int?>(BookingsStudioFilter.new);

/// The cubes to filter by; the filter is only offered when there are several.
final bookingFilterStudiosProvider = FutureProvider<List<Studio>>(
  (ref) => ref.watch(studioRepositoryProvider).getAllStudios(),
);

/// The signed-in user's bookings, latest appointment first. Invalidate after booking or
/// cancelling.
final bookingsPageProvider = FutureProvider<PageResponse<Booking>>((ref) async {
  final userId = ref.watch(sessionControllerProvider.select((session) => session.value?.user.id));
  if (userId == null) return const PageResponse(content: [], totalPages: 0);
  final page = ref.watch(bookingsPageIndexProvider);
  final studioId = ref.watch(bookingsStudioFilterProvider);
  return ref
      .watch(bookingRepositoryProvider)
      .getUserBookingsPage(userId: userId, page: page, size: bookingsPageSize, studioId: studioId);
});

/// The bookings the calendar shows: confirmed and done ones (as on the web), by start.
final calendarBookingsProvider = FutureProvider<List<Booking>>((ref) async {
  final userId = ref.watch(sessionControllerProvider.select((session) => session.value?.user.id));
  if (userId == null) return const [];
  return _calendarBookings(await ref.watch(bookingRepositoryProvider).getAllUserBookings(userId));
});

// --- Admin: everyone's bookings ---

/// Who and where the admin bookings list is limited to (null = all).
class AdminBookingsFilterState {
  const AdminBookingsFilterState({this.user, this.studioId});

  final UserName? user;
  final int? studioId;
}

class AdminBookingsFilter extends Notifier<AdminBookingsFilterState> {
  @override
  AdminBookingsFilterState build() => const AdminBookingsFilterState();

  void selectUser(UserName? user) => _set(AdminBookingsFilterState(user: user, studioId: state.studioId));

  void selectStudio(int? studioId) => _set(AdminBookingsFilterState(user: state.user, studioId: studioId));

  void clear() => _set(const AdminBookingsFilterState());

  void _set(AdminBookingsFilterState next) {
    state = next;
    ref.read(adminBookingsPageIndexProvider.notifier).goTo(0);
  }
}

final adminBookingsFilterProvider = NotifierProvider<AdminBookingsFilter, AdminBookingsFilterState>(
  AdminBookingsFilter.new,
);

final adminBookingsPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);

final adminBookingsPageProvider = FutureProvider<PageResponse<Booking>>((ref) {
  final filter = ref.watch(adminBookingsFilterProvider);
  return ref
      .watch(bookingRepositoryProvider)
      .getAllBookingsPage(
        page: ref.watch(adminBookingsPageIndexProvider),
        size: bookingsPageSize,
        userId: filter.user?.id,
        studioId: filter.studioId,
      );
});

/// Every user's name, for the admin's user filter (all pages; the user base is small).
final adminUserNamesProvider = FutureProvider<List<UserName>>((ref) async {
  final repository = ref.watch(adminUserRepositoryProvider);
  final all = await fetchAllPages((page, size) => repository.getUserNamesPage(page: page, size: size), pageSize: 100);
  return all..sort((a, b) => a.label.toLowerCase().compareTo(b.label.toLowerCase()));
});

/// The admin calendar: everyone's confirmed and done bookings, by start.
final adminCalendarBookingsProvider = FutureProvider<List<Booking>>((ref) async {
  final all = await ref.watch(bookingRepositoryProvider).getEveryBooking();
  return _calendarBookings(all);
});

List<Booking> _calendarBookings(List<Booking> all) =>
    all.where((booking) => booking.status == BookingStatus.confirmed || booking.status == BookingStatus.done).toList()
      ..sort((a, b) => a.start.compareTo(b.start));

/// Admin user details: every booking of one account, the latest first.
final adminUserBookingsProvider = FutureProvider.autoDispose.family<List<Booking>, int>((ref, userId) async {
  final all = await ref.watch(bookingRepositoryProvider).getAllUserBookings(userId);
  return all..sort((a, b) => b.start.compareTo(a.start));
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

/// Reloads everything that shows the user's bookings (list, calendar, details).
void refreshBookings(WidgetRef ref) {
  ref.invalidate(bookingsPageProvider);
  ref.invalidate(calendarBookingsProvider);
  ref.invalidate(adminBookingsPageProvider);
  ref.invalidate(adminCalendarBookingsProvider);
  ref.invalidate(bookingProvider);
  ref.invalidate(bookingPaymentProvider);
}

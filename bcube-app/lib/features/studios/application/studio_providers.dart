import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/bookings/booking_repository.dart';
import '../../../core/models/studio.dart';
import '../../../core/rules/rules.dart';
import '../../../core/network/api_envelope.dart';
import '../../../core/studios/studio_repository.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../../../shared/paging/page_index.dart';
import '../domain/booking_availability.dart';

const studiosPageSize = 10;

final studiosPageIndexProvider = NotifierProvider<PageIndex, int>(PageIndex.new);

final studiosPageProvider = FutureProvider<PageResponse<Studio>>((ref) {
  final page = ref.watch(studiosPageIndexProvider);
  return ref.watch(studioRepositoryProvider).getStudiosPage(page: page, size: studiosPageSize);
});

final studioProvider = FutureProvider.family<Studio, int>(
  (ref, id) => ref.watch(studioRepositoryProvider).getStudio(id),
);

/// Which times of a cube are free. Reload with `ref.invalidate(bookingAvailabilityProvider(id))`.
final bookingAvailabilityProvider = FutureProvider.family<BookingAvailability, int>((ref, studioId) async {
  final policy = ref.watch(bookingPolicyProvider.future);
  final slots = await ref.watch(bookingRepositoryProvider).getBookedSlots(studioId);
  return BookingAvailability(slots, await policy);
});

/// The day and time range chosen on a cube's detail screen, read again by the checkout.
class BookingDraft {
  const BookingDraft({required this.day, required this.start, required this.end});

  final CalendarDate day;
  final int start;
  final int end;

  int get minutes => end - start;
}

class BookingDraftController extends Notifier<BookingDraft?> {
  BookingDraftController(this.studioId);

  final int studioId;

  @override
  BookingDraft? build() => null;

  DateTime get _now => ref.read(clockProvider)();

  /// First visit: the first bookable day from today on, with the suggested range.
  void initialize(BookingAvailability availability) {
    if (state != null) return;
    var day = CalendarDate.ofInstant(_now);
    final last = availability.lastBookableDay(_now);
    while (!day.isAfter(last) && !availability.isSelectable(day, now: _now)) {
      day = day.addDays(1);
    }
    selectDay(day, availability);
  }

  void selectDay(CalendarDate day, BookingAvailability availability) {
    final range = availability.suggestedRange(day, now: _now);
    state = BookingDraft(
      day: day,
      start: range?.start ?? availability.defaultStart,
      end: range?.end ?? availability.defaultEnd,
    );
  }

  /// Keeps the duration when it still fits, otherwise picks the longest valid end up to it.
  void setStart(int start, BookingAvailability availability) {
    final draft = state;
    if (draft == null) return;
    final ends = availability.endSlotsFor(draft.day, start, now: _now);
    final wanted = start + draft.minutes;
    final end = ends.isEmpty ? wanted : ends.lastWhere((end) => end <= wanted, orElse: () => ends.first);
    state = BookingDraft(day: draft.day, start: start, end: end);
  }

  void setEnd(int end) {
    final draft = state;
    if (draft == null) return;
    state = BookingDraft(day: draft.day, start: draft.start, end: end);
  }

  void clear() => state = null;
}

final bookingDraftProvider = NotifierProvider.family<BookingDraftController, BookingDraft?, int>(
  BookingDraftController.new,
);

import '../../../core/models/booking.dart';
import '../../../core/notifications/local_notifications.dart';
import '../../../core/rules/rules.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';

/// iOS keeps at most 64 pending notifications per app; stay below that.
const maxScheduledReminders = 60;

/// The phone reminders for a customer's bookings, from the backend's rules: one
/// [BookingPolicy.reminderMinutesBeforeStart] before the start (unless already checked in) and
/// one per [BookingPolicy.reminderMinutesBeforeEnd] before the end (until checked out). Only
/// confirmed (or checked-in) bookings, only times after [now], earliest first.
List<ScheduledReminder> plannedReminders(
  Iterable<Booking> bookings,
  BookingPolicy policy,
  DateTime now,
  AppLocalizations l10n,
) {
  final reminders = <ScheduledReminder>[];
  for (final booking in bookings) {
    final active =
        booking.status == BookingStatus.confirmed || (booking.status == BookingStatus.done && booking.isCheckedIn);
    if (!active || booking.isCheckedOut || !booking.end.isAfter(now)) continue;
    final studio = booking.studio?.name ?? l10n.reminderStudioFallback;
    final end = ViennaTime.formatTime(booking.end);
    // Ids per booking: 0 = before the start, 1.. = before the end (stable across syncs).
    final base = booking.id * 10;
    if (!booking.isCheckedIn) {
      final at = booking.start.subtract(Duration(minutes: policy.reminderMinutesBeforeStart));
      if (at.isAfter(now)) {
        reminders.add(
          ScheduledReminder(
            id: base,
            bookingId: booking.id,
            at: at,
            title: l10n.reminderStartTitle,
            body: l10n.reminderStartBody(
              studio,
              ViennaTime.formatTime(booking.start),
              ViennaTime.formatTime(booking.checkInOpensAt ?? policy.checkInOpensAt(booking.start)),
            ),
          ),
        );
      }
    }
    final offsets = policy.reminderMinutesBeforeEnd.take(9).toList();
    for (var i = 0; i < offsets.length; i++) {
      final at = booking.end.subtract(Duration(minutes: offsets[i]));
      if (!at.isAfter(now) || !at.isAfter(booking.start)) continue;
      reminders.add(
        ScheduledReminder(
          id: base + i + 1,
          bookingId: booking.id,
          at: at,
          title: l10n.reminderEndTitle(offsets[i]),
          body: l10n.reminderEndBody(studio, end),
        ),
      );
    }
  }
  reminders.sort((a, b) => a.at.compareTo(b.at));
  return reminders.take(maxScheduledReminders).toList();
}

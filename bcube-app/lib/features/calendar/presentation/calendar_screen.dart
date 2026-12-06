import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../app/routes.dart';
import '../../../app/theme.dart';
import '../../../core/models/booking.dart';
import '../../../core/time/calendar_date.dart';
import '../../../core/time/clock.dart';
import '../../../core/time/vienna_time.dart';
import '../../../l10n/app_localizations.dart';
import '../../../shared/widgets/guest_prompt.dart';
import '../../../shared/widgets/async_value_view.dart';
import '../../../shared/widgets/bcube_card.dart';
import '../../../shared/widgets/headers.dart';
import '../../../shared/widgets/month_calendar.dart';
import '../../../shared/widgets/screens.dart';
import '../../bookings/application/booking_providers.dart';
import '../../bookings/presentation/widgets/booking_card.dart';

/// "Kalender" tab: a month with the days of the user's confirmed and done bookings marked.
/// Below it the bookings of the selected day, or of the month when no day is selected (web:
/// calendar view).
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key, this.admin = false});

  /// Everyone's bookings, with the customer on each card.
  final bool admin;

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  CalendarDate? _month;
  CalendarDate? _selected;

  void _select(CalendarDate day) => setState(() {
    // Tapping the selected day again goes back to the whole month.
    _selected = day == _selected ? null : day;
    _month = day;
  });

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    if (!widget.admin && ref.watch(isGuestProvider)) {
      return TabPage(
        title: l10n.tabCalendar,
        child: GuestPrompt(
          title: l10n.guestCalendarTitle,
          message: l10n.guestCalendarMessage,
          returnTo: AppRoutes.calendar,
        ),
      );
    }
    final today = CalendarDate.ofInstant(ref.watch(clockProvider)());
    final month = _month ?? today;
    final selected = _selected;
    final provider = widget.admin ? adminCalendarBookingsProvider : calendarBookingsProvider;
    final value = ref.watch(provider);

    return TabPage(
      title: l10n.tabCalendar,
      child: AsyncValueView(
        value: value,
        loadingMessage: l10n.calendarLoading,
        onRetry: () => ref.invalidate(provider),
        data: (bookings) {
          final days = {for (final booking in bookings) booking.date};
          final shown = bookings
              .where((booking) => selected == null ? booking.date.isSameMonth(month) : booking.date == selected)
              .toList();
          return RefreshIndicator(
            onRefresh: () => ref.refresh(provider.future),
            child: ListView(
              padding: const EdgeInsets.fromLTRB(BcubeSpacing.md, BcubeSpacing.xs, BcubeSpacing.md, BcubeSpacing.xl),
              children: [
                BcubeCard(
                  padding: const EdgeInsets.all(BcubeSpacing.sm),
                  child: MonthCalendar(
                    month: month,
                    today: today,
                    selected: selected,
                    hasMarker: days.contains,
                    onDaySelected: _select,
                    onMonthChanged: (next) => setState(() {
                      _month = next;
                      _selected = null;
                    }),
                  ),
                ),
                const SizedBox(height: BcubeSpacing.lg),
                AppSectionHeader(
                  title: selected == null
                      ? ViennaTime.formatMonthTitle(month.noon)
                      : ViennaTime.formatLongWeekdayDate(selected.noon),
                  trailing: selected == null
                      ? null
                      : TextButton(
                          onPressed: () => setState(() => _selected = null),
                          child: Text(l10n.calendarShowMonth, style: const TextStyle(color: BcubeColors.accent)),
                        ),
                ),
                const SizedBox(height: BcubeSpacing.sm),
                if (shown.isEmpty)
                  Padding(
                    padding: const EdgeInsets.symmetric(vertical: BcubeSpacing.md),
                    child: Text(
                      selected == null ? l10n.calendarMonthEmpty : l10n.calendarDayEmpty,
                      style: BcubeTextStyles.bodySecondary,
                      textAlign: TextAlign.center,
                    ),
                  )
                else
                  for (final Booking booking in shown) ...[
                    BookingCard(
                      booking: booking,
                      showCustomer: widget.admin,
                      onTap: () => context.go(
                        widget.admin
                            ? AppRoutes.adminCalendarBookingDetail(booking.id)
                            : AppRoutes.calendarBookingDetail(booking.id),
                      ),
                    ),
                    const SizedBox(height: BcubeSpacing.md),
                  ],
                const SizedBox(height: BcubeSpacing.sm),
                Center(
                  child: TextButton(
                    onPressed: () => context.go(widget.admin ? AppRoutes.adminBookings : AppRoutes.bookings),
                    child: Text(l10n.calendarAllBookings, style: const TextStyle(color: BcubeColors.accent)),
                  ),
                ),
              ],
            ),
          );
        },
      ),
    );
  }
}

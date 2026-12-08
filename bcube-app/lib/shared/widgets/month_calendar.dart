import 'package:intl/intl.dart';

import '../../app/language.dart';

import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../core/time/calendar_date.dart';
import '../../core/time/vienna_time.dart';
import '../../l10n/app_localizations.dart';

/// Month grid (Monday first) with a selected day, today's ring, disabled days and a dot for
/// days with entries. Used by the booking picker and, later, the calendar tabs.
class MonthCalendar extends StatelessWidget {
  const MonthCalendar({
    super.key,
    required this.month,
    required this.today,
    required this.onMonthChanged,
    this.selected,
    this.onDaySelected,
    this.isEnabled,
    this.hasMarker,
    this.firstMonth,
    this.lastMonth,
  });

  /// Any day of the shown month.
  final CalendarDate month;
  final CalendarDate today;
  final CalendarDate? selected;
  final ValueChanged<CalendarDate>? onDaySelected;
  final ValueChanged<CalendarDate> onMonthChanged;

  /// Days that may not be picked are shown dimmed. Null: all days enabled.
  final bool Function(CalendarDate day)? isEnabled;
  final bool Function(CalendarDate day)? hasMarker;

  /// Navigation bounds (inclusive).
  final CalendarDate? firstMonth;
  final CalendarDate? lastMonth;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final first = month.firstOfMonth;
    final canGoBack = firstMonth == null || first.isAfter(firstMonth!.firstOfMonth);
    final canGoForward = lastMonth == null || first.isBefore(lastMonth!.firstOfMonth);
    final leading = first.weekday - 1; // empty cells before the 1st
    final cells = ((leading + first.daysInMonth) / 7).ceil() * 7;
    // A Monday, for the weekday header.
    final monday = CalendarDate(2024, 1, 1);

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              tooltip: l10n.calendarPreviousMonth,
              onPressed: canGoBack ? () => onMonthChanged(first.addMonths(-1)) : null,
              icon: const Icon(Icons.chevron_left_rounded),
            ),
            Expanded(
              child: Text(
                ViennaTime.formatMonthTitle(first.noon),
                textAlign: TextAlign.center,
                style: BcubeTextStyles.headline,
              ),
            ),
            IconButton(
              tooltip: l10n.calendarNextMonth,
              onPressed: canGoForward ? () => onMonthChanged(first.addMonths(1)) : null,
              icon: const Icon(Icons.chevron_right_rounded),
            ),
          ],
        ),
        const SizedBox(height: BcubeSpacing.xs),
        Row(
          children: [
            for (var i = 0; i < 7; i++)
              Expanded(
                child: ExcludeSemantics(
                  child: Text(
                    DateFormat.E(AppIntl.intlLocale).format(monday.addDays(i).noon).replaceAll('.', ''),
                    textAlign: TextAlign.center,
                    style: BcubeTextStyles.caption,
                  ),
                ),
              ),
          ],
        ),
        const SizedBox(height: BcubeSpacing.xs),
        for (var row = 0; row < cells ~/ 7; row++)
          Row(
            children: [
              for (var column = 0; column < 7; column++)
                Expanded(child: _cell(first.addDays(row * 7 + column - leading), first)),
            ],
          ),
      ],
    );
  }

  Widget _cell(CalendarDate day, CalendarDate first) {
    if (!day.isSameMonth(first)) return const SizedBox(height: 46);
    final enabled = isEnabled?.call(day) ?? true;
    return _DayCell(
      day: day,
      selected: day == selected,
      today: day == today,
      enabled: enabled,
      marker: hasMarker?.call(day) ?? false,
      onTap: enabled && onDaySelected != null ? () => onDaySelected!(day) : null,
    );
  }
}

class _DayCell extends StatelessWidget {
  const _DayCell({
    required this.day,
    required this.selected,
    required this.today,
    required this.enabled,
    required this.marker,
    required this.onTap,
  });

  final CalendarDate day;
  final bool selected;
  final bool today;
  final bool enabled;
  final bool marker;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final foreground = selected ? Colors.black : (enabled ? BcubeColors.textPrimary : BcubeColors.textSecondary);
    return Semantics(
      button: onTap != null,
      selected: selected,
      enabled: enabled,
      label: ViennaTime.formatLongWeekdayDate(day.noon),
      excludeSemantics: true,
      child: Opacity(
        opacity: enabled ? 1 : 0.35,
        child: InkResponse(
          onTap: onTap,
          radius: 22,
          child: SizedBox(
            height: 46,
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: selected ? BcubeColors.accent : null,
                  border: today && !selected ? Border.all(color: BcubeColors.accent, width: 1.5) : null,
                ),
                // The number has to fit the 38 pt circle: it grows with the system text size only
                // up to 1.2 times (screen readers read the full date from the label above).
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      '${day.day}',
                      textScaler: MediaQuery.textScalerOf(context).clamp(maxScaleFactor: 1.2),
                      style: TextStyle(color: foreground, fontWeight: FontWeight.w600, fontSize: 15),
                    ),
                    Container(
                      width: 5,
                      height: 5,
                      margin: const EdgeInsets.only(top: 2),
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: marker ? (selected ? Colors.black : BcubeColors.accent) : Colors.transparent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

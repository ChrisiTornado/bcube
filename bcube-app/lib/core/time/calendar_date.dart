import 'package:timezone/timezone.dart' as tz;

import 'vienna_time.dart';

/// A calendar day without time or zone (the backend's `LocalDate`, `yyyy-MM-dd`).
///
/// Booking days are Vienna days. Keeping them as plain dates avoids the classic bug of a
/// DateTime at local midnight turning into the previous day when converted to another zone.
class CalendarDate implements Comparable<CalendarDate> {
  CalendarDate(int year, int month, int day) : this._(DateTime.utc(year, month, day));

  CalendarDate._(DateTime utc) : year = utc.year, month = utc.month, day = utc.day;

  /// The Vienna calendar day [instant] falls on.
  factory CalendarDate.ofInstant(DateTime instant) {
    final vienna = ViennaTime.inVienna(instant);
    return CalendarDate(vienna.year, vienna.month, vienna.day);
  }

  /// Today in Vienna.
  factory CalendarDate.today() => CalendarDate.ofInstant(DateTime.now());

  /// `yyyy-MM-dd`, or null if it is not a valid date.
  static CalendarDate? tryParse(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final date = CalendarDate(int.parse(match[1]!), int.parse(match[2]!), int.parse(match[3]!));
    return date.key == value.trim() ? date : null;
  }

  final int year;
  final int month;
  final int day;

  DateTime get _utc => DateTime.utc(year, month, day);

  /// `yyyy-MM-dd`, the backend's format and a stable map key.
  String get key => '${year.toString().padLeft(4, '0')}-${_two(month)}-${_two(day)}';

  /// `dd.MM.yyyy`, the format `POST /api/bookings` expects.
  String get bookingFormat => '${_two(day)}.${_two(month)}.${year.toString().padLeft(4, '0')}';

  /// 1 = Monday ... 7 = Sunday.
  int get weekday => _utc.weekday;

  CalendarDate addDays(int days) => CalendarDate._(_utc.add(Duration(days: days)));

  CalendarDate get firstOfMonth => CalendarDate(year, month, 1);

  /// First day of the month [months] away (negative goes back).
  CalendarDate addMonths(int months) => CalendarDate(year, month + months, 1);

  /// The same day [months] later, clamped to the end of a shorter month (31.01. + 1 = 28.02.),
  /// like Java's `LocalDate.plusMonths`.
  CalendarDate plusMonths(int months) {
    final first = addMonths(months);
    return CalendarDate(first.year, first.month, day > first.daysInMonth ? first.daysInMonth : day);
  }

  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  bool isSameMonth(CalendarDate other) => year == other.year && month == other.month;

  bool isBefore(CalendarDate other) => compareTo(other) < 0;

  bool isAfter(CalendarDate other) => compareTo(other) > 0;

  /// The instant this day at [minutes] after midnight is in Vienna (DST-aware).
  tz.TZDateTime atMinutes(int minutes) =>
      tz.TZDateTime(ViennaTime.location, year, month, day, minutes ~/ 60, minutes % 60);

  /// Noon in Vienna: a safe instant for formatting this day with the ViennaTime formatters.
  tz.TZDateTime get noon => atMinutes(12 * 60);

  @override
  int compareTo(CalendarDate other) => key.compareTo(other.key);

  @override
  bool operator ==(Object other) => other is CalendarDate && other.key == key;

  @override
  int get hashCode => key.hashCode;

  @override
  String toString() => key;

  static String _two(int value) => value.toString().padLeft(2, '0');
}

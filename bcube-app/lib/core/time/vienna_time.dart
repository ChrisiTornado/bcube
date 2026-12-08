import 'package:intl/intl.dart';

import '../../app/language.dart';

import 'package:timezone/data/latest.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

/// All bcube dates and times are shown in Europe/Vienna, whatever time zone the phone is in.
/// Port of the iOS `Date+bcube.swift` helpers.
///
/// Backend formats: `date` is a `LocalDate` (`yyyy-MM-dd`), `startTime`/`endTime` are `Instant`s
/// (ISO-8601 with `Z` or an offset). Call [ViennaTime.init] once before use (main() and tests).
abstract final class ViennaTime {
  static tz.Location? _location;

  static void init() {
    if (_location != null) return;
    tzdata.initializeTimeZones();
    _location = tz.getLocation('Europe/Vienna');
  }

  static tz.Location get location {
    final location = _location;
    if (location == null) {
      throw StateError('ViennaTime.init() must be called before use');
    }
    return location;
  }

  static String get _locale => AppIntl.intlLocale;
  static bool get _en => AppIntl.isEnglish;

  static tz.TZDateTime now() => tz.TZDateTime.now(location);

  static tz.TZDateTime inVienna(DateTime instant) => tz.TZDateTime.from(instant, location);

  /// `yyyy-MM-dd` as noon in Vienna (noon keeps the day stable across DST shifts).
  static tz.TZDateTime? parseDate(String value) {
    final match = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$').firstMatch(value.trim());
    if (match == null) return null;
    final year = int.parse(match[1]!);
    final month = int.parse(match[2]!);
    final day = int.parse(match[3]!);
    final date = tz.TZDateTime(location, year, month, day, 12);
    if (date.year != year || date.month != month || date.day != day) return null;
    return date;
  }

  /// An ISO-8601 instant (`Z` or `+hh:mm`) in Vienna time. Strings without a zone are rejected:
  /// DateTime.parse would read them in the phone's zone, which is exactly the bug to avoid.
  static tz.TZDateTime? parseInstant(String value) {
    final trimmed = value.trim();
    if (!RegExp(r'T\d{2}:\d{2}.*(Z|[+-]\d{2}:?\d{2})$').hasMatch(trimmed)) return null;
    final parsed = DateTime.tryParse(trimmed);
    return parsed == null ? null : inVienna(parsed);
  }

  /// `HH:mm` for an instant, or the first `HH:mm` found in other strings (e.g. `10:30:00`),
  /// or the input unchanged - same fallback order as the iOS `formattedTime`.
  static String timeLabel(String value) {
    final instant = parseInstant(value);
    if (instant != null) return formatTime(instant);
    final match = RegExp(r'\b\d{2}:\d{2}\b').firstMatch(value);
    return match?.group(0) ?? value;
  }

  /// Minutes since midnight (Vienna) of an instant or an `HH:mm[:ss]` string.
  static int? minutesOfDay(String value) {
    final instant = parseInstant(value);
    if (instant != null) return instant.hour * 60 + instant.minute;
    final match = RegExp(r'^(\d{1,2}):(\d{2})').firstMatch(value.trim());
    if (match == null) return null;
    return int.parse(match[1]!) * 60 + int.parse(match[2]!);
  }

  /// `yyyy-MM-dd` of the Vienna calendar day the instant falls on (the backend's `date` format).
  static String dayKey(DateTime instant) {
    final vienna = _vienna(instant);
    return '${vienna.year.toString().padLeft(4, '0')}-${_two(vienna.month)}-${_two(vienna.day)}';
  }

  static bool isBeforeToday(DateTime instant) => dayKey(instant).compareTo(dayKey(now())) < 0;

  static bool isSameDay(DateTime a, DateTime b) => dayKey(a) == dayKey(b);

  // Formatting in the app's language. Requires initializeDateFormatting for de_AT and en_GB (main()).
  static String formatTime(DateTime instant) => DateFormat('HH:mm', _locale).format(_vienna(instant));

  /// 05.12.2026
  static String formatBookingDate(DateTime instant) =>
      DateFormat(_en ? 'dd/MM/yyyy' : 'dd.MM.yyyy', _locale).format(_vienna(instant));

  /// 05. Dezember, 2026
  static String formatDate(DateTime instant) =>
      DateFormat(_en ? 'd MMMM yyyy' : 'dd. MMMM, yyyy', _locale).format(_vienna(instant));

  /// Dezember 2026
  static String formatMonthTitle(DateTime instant) => DateFormat('LLLL yyyy', _locale).format(_vienna(instant));

  /// Samstag, 05. Dezember 2026
  static String formatLongWeekdayDate(DateTime instant) =>
      DateFormat(_en ? 'EEEE, d MMMM yyyy' : 'EEEE, dd. MMMM yyyy', _locale).format(_vienna(instant));

  /// Sa.
  static String formatWeekday(DateTime instant) => DateFormat('EEE', _locale).format(_vienna(instant));

  /// DateFormat formats the wall-clock fields it is given, so convert to Vienna first.
  static DateTime _vienna(DateTime instant) =>
      instant is tz.TZDateTime && instant.location == location ? instant : inVienna(instant);

  static String _two(int value) => value.toString().padLeft(2, '0');
}

import 'package:app/core/time/vienna_time.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';

void main() {
  setUpAll(() async {
    ViennaTime.init();
    await initializeDateFormatting('de_AT');
  });

  group('parseDate', () {
    test('reads yyyy-MM-dd as noon in Vienna', () {
      final date = ViennaTime.parseDate('2026-12-05')!;
      expect([date.year, date.month, date.day, date.hour], [2026, 12, 5, 12]);
      expect(date.location.name, 'Europe/Vienna');
    });

    test('rejects other shapes and impossible dates', () {
      expect(ViennaTime.parseDate('05.12.2026'), isNull);
      expect(ViennaTime.parseDate('2026-02-30'), isNull);
      expect(ViennaTime.parseDate(''), isNull);
    });
  });

  group('parseInstant', () {
    test('converts UTC instants to Vienna wall-clock time (winter, UTC+1)', () {
      final value = ViennaTime.parseInstant('2026-12-05T09:30:00Z')!;
      expect([value.hour, value.minute], [10, 30]);
    });

    test('handles summer time (UTC+2) and fractional seconds', () {
      final value = ViennaTime.parseInstant('2026-07-01T08:00:00.123Z')!;
      expect(value.hour, 10);
    });

    test('handles explicit offsets', () {
      final value = ViennaTime.parseInstant('2026-12-05T10:00:00+01:00')!;
      expect(value.hour, 10);
    });

    test('rejects strings without a zone instead of reading them in the phone zone', () {
      expect(ViennaTime.parseInstant('2026-12-05T10:00:00'), isNull);
      expect(ViennaTime.parseInstant('10:00'), isNull);
    });
  });

  group('timeLabel', () {
    test('instant -> Vienna HH:mm', () => expect(ViennaTime.timeLabel('2026-12-05T17:15:00Z'), '18:15'));
    test('time string -> first HH:mm', () => expect(ViennaTime.timeLabel('10:30:00'), '10:30'));
    test('anything else unchanged', () => expect(ViennaTime.timeLabel('morgen'), 'morgen'));
  });

  group('minutesOfDay', () {
    test('instant', () => expect(ViennaTime.minutesOfDay('2026-12-05T09:30:00Z'), 10 * 60 + 30));
    test('HH:mm', () => expect(ViennaTime.minutesOfDay('08:15'), 8 * 60 + 15));
    test('HH:mm:ss', () => expect(ViennaTime.minutesOfDay('23:59:00'), 23 * 60 + 59));
    test('invalid', () => expect(ViennaTime.minutesOfDay('abc'), isNull));
  });

  group('dayKey', () {
    test('uses the Vienna day, not the UTC day', () {
      // 23:30 UTC on Dec 5 is already Dec 6 in Vienna.
      expect(ViennaTime.dayKey(DateTime.utc(2026, 12, 5, 23, 30)), '2026-12-06');
    });

    test('round-trips parseDate', () {
      expect(ViennaTime.dayKey(ViennaTime.parseDate('2026-03-29')!), '2026-03-29');
    });

    test('isBeforeToday', () {
      expect(ViennaTime.isBeforeToday(DateTime.utc(2000)), isTrue);
      expect(ViennaTime.isBeforeToday(ViennaTime.now()), isFalse);
    });
  });

  group('formatting (de_AT)', () {
    final instant = DateTime.utc(2026, 12, 5, 9, 30);

    test('booking date', () => expect(ViennaTime.formatBookingDate(instant), '05.12.2026'));
    test('time', () => expect(ViennaTime.formatTime(instant), '10:30'));
    test('month title', () => expect(ViennaTime.formatMonthTitle(instant), 'Dezember 2026'));
    test('long weekday date', () => expect(ViennaTime.formatLongWeekdayDate(instant), 'Samstag, 05. Dezember 2026'));
    test('formatted date', () => expect(ViennaTime.formatDate(instant), '05. Dezember, 2026'));
  });
}

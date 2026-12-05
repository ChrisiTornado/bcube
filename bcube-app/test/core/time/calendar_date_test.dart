import 'package:app/core/time/calendar_date.dart';
import 'package:app/core/time/vienna_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  setUpAll(ViennaTime.init);

  test('parse and format', () {
    final date = CalendarDate.tryParse('2026-02-03')!;
    expect(date.key, '2026-02-03');
    expect(date.bookingFormat, '03.02.2026');
    expect(CalendarDate.tryParse('2026-02-30'), isNull);
    expect(CalendarDate.tryParse('3.2.2026'), isNull);
  });

  test('arithmetic across months, years and leap days', () {
    expect(CalendarDate(2026, 12, 31).addDays(1), CalendarDate(2027, 1, 1));
    expect(CalendarDate(2028, 3, 1).addDays(-1), CalendarDate(2028, 2, 29));
    expect(CalendarDate(2026, 1, 15).addMonths(-1), CalendarDate(2025, 12, 1));
    expect(CalendarDate(2028, 2, 10).daysInMonth, 29);
    expect(CalendarDate(2026, 12, 7).weekday, DateTime.monday);
  });

  test('the Vienna day of an instant, not the phone zone or UTC day', () {
    // 23:30 UTC on Dec 5 is already Dec 6 in Vienna (UTC+1).
    expect(CalendarDate.ofInstant(DateTime.utc(2026, 12, 5, 23, 30)), CalendarDate(2026, 12, 6));
    expect(CalendarDate.ofInstant(DateTime.utc(2026, 7, 1, 21, 59)), CalendarDate(2026, 7, 1));
    expect(
      CalendarDate.ofInstant(DateTime.utc(2026, 7, 1, 22, 0)),
      CalendarDate(2026, 7, 2),
      reason: 'UTC+2 in summer',
    );
  });

  test('atMinutes is Vienna wall clock', () {
    expect(CalendarDate(2026, 12, 5).atMinutes(13 * 60 + 15).toUtc(), DateTime.utc(2026, 12, 5, 12, 15));
    expect(CalendarDate(2026, 7, 5).atMinutes(13 * 60 + 15).toUtc(), DateTime.utc(2026, 7, 5, 11, 15));
  });

  test('ordering and equality', () {
    final a = CalendarDate(2026, 12, 5);
    expect(a, CalendarDate(2026, 12, 5));
    expect({a, CalendarDate(2026, 12, 5)}, hasLength(1));
    expect(a.isBefore(CalendarDate(2027, 1, 1)), isTrue);
    expect(a.isSameMonth(CalendarDate(2026, 12, 31)), isTrue);
  });
}

import { SimpleChange } from '@angular/core';
import { TestBed, fakeAsync, tick } from '@angular/core/testing';
import { provideTestRules, TEST_BOOKING_RULES } from '@core/services/rules.service.testing';
import { Booking } from '@models/booking.model';
import { BookingStatus } from '@models/booking-status.model';
import { BookingTimePickerComponent } from './booking-time-picker.component';

function makeBooking(date: string, startTime: string, endTime: string): Booking {
  return {
    id: 1,
    studio: {} as Booking['studio'],
    user: {} as Booking['user'],
    date,
    startTime,
    endTime,
    status: BookingStatus.CONFIRMED,
    createdAt: startTime
  };
}

describe('BookingTimePickerComponent', () => {
  let component: BookingTimePickerComponent;

  beforeEach(() => {
    TestBed.configureTestingModule({ providers: [provideTestRules()] });
    component = TestBed.runInInjectionContext(() => new BookingTimePickerComponent());
  });

  it('creates', () => {
    expect(component).toBeTruthy();
  });

  it('nothing is preselected', () => {
    expect(component.startTime).toBeNull();
    expect(component.endTime).toBeNull();
  });

  it('an open start list scrolls to 12:00 instead of 00:00', fakeAsync(() => {
    const host = document.createElement('div');
    host.innerHTML = '<div class="p-select-overlay"><div class="p-select-list-container" style="height:40px;overflow:auto">'
      + Array.from({ length: 96 }, (_, i) => `<li style="height:20px" aria-label="${String(Math.floor(i / 4)).padStart(2, '0')}:${String((i % 4) * 15).padStart(2, '0')}"></li>`).join('')
      + '</div></div>';
    document.body.appendChild(host);
    component.scrollListTo('start');
    tick();
    expect(host.querySelector('.p-select-list-container')!.scrollTop).toBe(48 * 20);
    host.remove();
  }));

  describe('isEndTimeValid', () => {
    it('is valid when either time is unset', () => {
      expect(component.isEndTimeValid()).toBeTrue();
    });

    it('is valid when end time is after start time', () => {
      component.startTime = new Date(2026, 0, 1, 9, 0);
      component.endTime = new Date(2026, 0, 1, 11, 0);
      expect(component.isEndTimeValid()).toBeTrue();
    });

    it('is invalid when end time is before or equal to start time', () => {
      component.startTime = new Date(2026, 0, 1, 11, 0);
      component.endTime = new Date(2026, 0, 1, 9, 0);
      expect(component.isEndTimeValid()).toBeFalse();

      component.endTime = new Date(2026, 0, 1, 11, 0);
      expect(component.isEndTimeValid()).toBeFalse();
    });
  });

  describe('isTooSoon', () => {
    it('treats a missing date or start time as too soon', () => {
      expect(component.isTooSoon()).toBeTrue();
    });

    it('is true for a date/time far in the past', () => {
      component.date = new Date(2000, 0, 1);
      component.startTime = new Date(2000, 0, 1, 9, 0);
      expect(component.isTooSoon()).toBeTrue();
    });

    it('is true within the cut-off and false from it on', () => {
      jasmine.clock().install();
      jasmine.clock().mockDate(new Date(2099, 0, 1, 9, 0));
      try {
        component.date = new Date(2099, 0, 1);
        component.startTime = new Date(2099, 0, 1, 9, 45);
        expect(component.isTooSoon()).toBeTrue();
        component.startTime = new Date(2099, 0, 1, 10, 0);
        expect(component.isTooSoon()).toBeFalse();
      } finally {
        jasmine.clock().uninstall();
      }
    });

    it('is false for a date/time far in the future', () => {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 9, 0);
      expect(component.isTooSoon()).toBeFalse();
    });
  });

  describe('checkTimeConflict', () => {
    it('clears the conflict flag when date or times are missing', () => {
      component.hasTimeConflict = true;
      component.checkTimeConflict();
      expect(component.hasTimeConflict).toBeFalse();
    });

    it('clears the conflict flag when end time is not after start time', () => {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 11, 0);
      component.endTime = new Date(2099, 0, 1, 9, 0);
      component.checkTimeConflict();
      expect(component.hasTimeConflict).toBeFalse();
    });

    it('detects an overlap with an existing booking on the same day', () => {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 10, 0);
      component.endTime = new Date(2099, 0, 1, 12, 0);
      component.bookings = [makeBooking('2099-01-01', '2099-01-01T11:00:00', '2099-01-01T13:00:00')];

      component.checkTimeConflict();

      expect(component.hasTimeConflict).toBeTrue();
    });

    it('keeps the break before and after a booking free', () => {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 10, 0);
      component.endTime = new Date(2099, 0, 1, 12, 0);
      component.bookings = [makeBooking('2099-01-01', '2099-01-01T12:00:00', '2099-01-01T13:00:00')];

      component.checkTimeConflict();
      expect(component.hasTimeConflict).toBeTrue();

      component.endTime = new Date(2099, 0, 1, 11, 45);
      component.checkTimeConflict();
      expect(component.hasTimeConflict).toBeFalse();
    });

    it('ignores bookings on a different day', () => {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 10, 0);
      component.endTime = new Date(2099, 0, 1, 12, 0);
      component.bookings = [makeBooking('2099-01-02', '2099-01-02T10:00:00', '2099-01-02T12:00:00')];

      component.checkTimeConflict();

      expect(component.hasTimeConflict).toBeFalse();
    });
  });

  describe('canBook', () => {
    function makeBookable(): void {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 10, 0);
      component.endTime = new Date(2099, 0, 1, 12, 0);
    }

    it('is false when any required field is missing', () => {
      expect(component.canBook()).toBeFalse();
    });

    it('is true for a fully valid, conflict-free, future booking', () => {
      makeBookable();
      expect(component.canBook()).toBeTrue();
    });

    it('is false when the selected date is disabled', () => {
      makeBookable();
      component.disabledDates = [new Date(2099, 0, 1)];
      expect(component.canBook()).toBeFalse();
    });

    it('is false when there is a time conflict', () => {
      makeBookable();
      component.bookings = [makeBooking('2099-01-01', '2099-01-01T11:00:00', '2099-01-01T13:00:00')];
      component.checkTimeConflict();
      expect(component.canBook()).toBeFalse();
    });

    it('is false when end time is not after start time', () => {
      makeBookable();
      component.endTime = new Date(2099, 0, 1, 9, 0);
      expect(component.canBook()).toBeFalse();
    });
  });

  describe('normalizeToSlot', () => {
    it('returns null for a null input', () => {
      expect(component.normalizeToSlot(null)).toBeNull();
    });

    it('rounds down within the lower half of a quarter-hour window', () => {
      const result = component.normalizeToSlot(new Date(2026, 0, 1, 9, 22));
      expect(result?.getMinutes()).toBe(15);
    });

    it('rounds up within the upper half of a quarter-hour window', () => {
      const result = component.normalizeToSlot(new Date(2026, 0, 1, 9, 23));
      expect(result?.getMinutes()).toBe(30);
    });

    it('zeroes out seconds and milliseconds', () => {
      const result = component.normalizeToSlot(new Date(2026, 0, 1, 9, 0, 45, 500));
      expect(result?.getSeconds()).toBe(0);
      expect(result?.getMilliseconds()).toBe(0);
    });
  });

  describe('ngOnChanges', () => {
    it('re-checks the time conflict when the date input changes', () => {
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 10, 0);
      component.endTime = new Date(2099, 0, 1, 12, 0);
      component.bookings = [makeBooking('2099-01-01', '2099-01-01T11:00:00', '2099-01-01T13:00:00')];

      component.ngOnChanges({ date: {} as any });

      expect(component.hasTimeConflict).toBeTrue();
    });

    it('does nothing when an unrelated input changes', () => {
      component.hasTimeConflict = false;
      component.date = new Date(2099, 0, 1);
      component.startTime = new Date(2099, 0, 1, 10, 0);
      component.endTime = new Date(2099, 0, 1, 12, 0);
      component.bookings = [makeBooking('2099-01-01', '2099-01-01T11:00:00', '2099-01-01T13:00:00')];

      component.ngOnChanges({ disabledDates: {} as any });

      expect(component.hasTimeConflict).toBeFalse();
    });
  });

  describe('free times as lists', () => {
    // A day far ahead (no cut-off) with a booking 14:00-16:00; the break is 15 minutes.
    const day = new Date(2099, 0, 1);
    const at = (h: number, m = 0) => h * 60 + m;

    beforeEach(() => {
      component.date = day;
      component.bookings = [makeBooking('2099-01-01', new Date(2099, 0, 1, 14, 0).toISOString(), new Date(2099, 0, 1, 16, 0).toISOString())];
    });

    const free = (options: { value: number; disabled?: boolean }[]) => options.filter(o => !o.disabled).map(o => o.value);

    it('greys out starts that are taken, including the break around a booking', () => {
      const starts = free(component.startOptions);
      expect(starts).toContain(at(13, 30));
      expect(starts).not.toContain(at(13, 45));
      expect(starts).not.toContain(at(15, 0));
      expect(starts).toContain(at(16, 15));
      expect(component.startOptions[0].label).toBe('00:00');
      expect(component.startOptions.length).toBe(95, 'every slot is listed, taken ones greyed out');
    });

    it('ends after the next booking are greyed out', () => {
      component.selectStart(at(12, 0));
      const ends = free(component.endOptions);
      expect(ends[0]).toBe(at(12, 15));
      expect(ends[ends.length - 1]).toBe(at(13, 45));
      expect(component.endOptions.find(o => o.value === at(17, 0))!.disabled).toBeTrue();
    });

    it('a start picks the usual length right away, shortened to what is free', () => {
      const emitted: ({ startTime: Date; endTime: Date } | null)[] = [];
      component.rangeChange.subscribe(value => emitted.push(value));

      component.selectStart(at(9, 0));
      expect(component.endMinutes).toBe(at(12, 0), 'usual length: 3 hours');
      expect(emitted[emitted.length - 1]).toEqual({ startTime: new Date(2099, 0, 1, 9, 0), endTime: new Date(2099, 0, 1, 12, 0) });

      component.selectStart(at(12, 30));
      expect(component.endMinutes).toBe(at(13, 45), 'up to the break before the booking');
    });

    it('a changed end is passed on; no start, no range', () => {
      const emitted: ({ startTime: Date; endTime: Date } | null)[] = [];
      component.rangeChange.subscribe(value => emitted.push(value));
      component.selectStart(at(9, 0));
      component.selectEnd(at(10, 0));
      expect(emitted[emitted.length - 1]!.endTime).toEqual(new Date(2099, 0, 1, 10, 0));

      component.selectStart(null);
      expect(component.endTime).toBeNull();
      expect(emitted[emitted.length - 1]).toBeNull();
    });

    it('times can be chosen before the day; taken ones then show as such', () => {
      component.date = null;
      expect(free(component.startOptions).length).toBe(95, 'no day: every time is open');
      component.selectStart(at(14, 0));
      expect(component.endMinutes).toBe(at(17, 0), 'the usual length');
      expect(component.canBook()).toBeFalse();

      const emitted: ({ startTime: Date; endTime: Date } | null)[] = [];
      component.rangeChange.subscribe(value => emitted.push(value));
      component.date = day;
      component.ngOnChanges({ date: new SimpleChange(null, day, false) });
      expect(component.startMinutes).toBe(at(14, 0), 'kept');
      expect(component.chosenTimeTaken).toBeTrue();
      expect(emitted[emitted.length - 1]).toBeNull();

      component.selectStart(at(9, 0));
      expect(component.chosenTimeTaken).toBeFalse();
      expect(emitted[emitted.length - 1]).not.toBeNull();
    });
  });

  describe('reset', () => {
    it('clears the picked times and the conflict flag', () => {
      component.selectStart(8 * 60);
      component.hasTimeConflict = true;

      component.reset();

      expect(component.startTime).toBeNull();
      expect(component.endTime).toBeNull();
      expect(component.hasTimeConflict).toBeFalse();
    });
  });

  describe('rules from the backend', () => {
    it('rounds to the configured slot grid and preselects the configured range', () => {
      TestBed.resetTestingModule();
      TestBed.configureTestingModule({
        providers: [provideTestRules({ ...TEST_BOOKING_RULES, slotMinutes: 30, defaultStart: '10:00', defaultEnd: '11:30', bookingHorizonMonths: 6, fullRefundHoursBefore: 48, lateRefundPercent: 25 })]
      });
      const picker = TestBed.runInInjectionContext(() => new BookingTimePickerComponent());

      expect(picker.normalizeToSlot(new Date(2026, 0, 1, 9, 14))!.getMinutes()).toBe(0);
      expect(picker.normalizeToSlot(new Date(2026, 0, 1, 9, 16))!.getMinutes()).toBe(30);
      picker.setDefaultTime('start');
      picker.setDefaultTime('end');
      expect([picker.startTime!.getHours(), picker.startTime!.getMinutes()]).toEqual([10, 0]);
      expect([picker.endTime!.getHours(), picker.endTime!.getMinutes()]).toEqual([11, 30]);
    });

    it('cannot book without rules', () => {
      TestBed.resetTestingModule();
      TestBed.configureTestingModule({ providers: [provideTestRules(null, null)] });
      const picker = TestBed.runInInjectionContext(() => new BookingTimePickerComponent());
      picker.date = new Date(Date.now() + 3 * 86_400_000);
      picker.startTime = new Date(2026, 0, 1, 10, 0);
      picker.endTime = new Date(2026, 0, 1, 12, 0);
      expect(picker.canBook()).toBeFalse();
    });
  });
});

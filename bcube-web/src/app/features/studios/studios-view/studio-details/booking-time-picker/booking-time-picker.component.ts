import { Component, EventEmitter, Input, OnChanges, Output, SimpleChanges, ChangeDetectionStrategy, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { SelectModule } from 'primeng/select';
import { BookedSlot } from '@models/booked-slot.model';
import { toIsoDate } from '@shared/util/booking-time.util';
import { RulesService } from '@core/services/rules.service';

const DAY_MINUTES = 24 * 60;

export interface TimeOption {
  label: string;
  /** Minutes since midnight. */
  value: number;
  /** Taken (or too soon) on the chosen day. */
  disabled?: boolean;
}

@Component({
    selector: 'app-booking-time-picker',
    imports: [FormsModule, SelectModule],
    templateUrl: './booking-time-picker.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './booking-time-picker.component.css'
})
export class BookingTimePickerComponent implements OnChanges {
  @Input() date: Date | null = null;
  @Input() bookings: BookedSlot[] = [];
  @Input() disabledDates: Date[] = [];
  /** Locked while a booking for the chosen range waits for its payment. */
  @Input() locked = false;
  /** Set once someone tried to continue: only then is a missing day or time called out. */
  @Input() showMissing = false;

  get missing(): boolean {
    return this.showMissing && !this.canBook();
  }

  /** The chosen range when it can be booked, else null (the payment step below follows it). */
  @Output() rangeChange = new EventEmitter<{ startTime: Date; endTime: Date } | null>();

  startTime: Date | null = null;
  endTime: Date | null = null;
  hasTimeConflict = false;

  /** Slot grid, preselected range, cut-off and break come from booking-service (GET /api/bookings/rules). */
  private readonly rulesService = inject(RulesService);
  readonly rules = this.rulesService.booking;

  /**
   * Nothing is preselected, but an open list starts at the usual time (12:00, the end at 15:00 or
   * the usual length after the start) instead of 00:00. With a choice, PrimeNG shows that one.
   */
  scrollListTo(which: 'start' | 'end'): void {
    if (!this.rules || (which === 'start' ? this.startTime : this.endTime)) return;
    const usualStart = this.parseTime(this.rules.defaultStart);
    const target = which === 'start'
      ? usualStart
      : (this.startMinutes ?? usualStart) + this.defaultLength();
    // The overlay (appended to body) is rendered right after onShow.
    setTimeout(() => {
      const item = document.querySelector<HTMLElement>(`.p-select-overlay li[aria-label="${this.label(target)}"]`);
      const list = item?.closest<HTMLElement>('.p-select-list-container');
      if (item && list) {
        list.scrollTop += item.getBoundingClientRect().top - list.getBoundingClientRect().top;
      }
    });
  }

  private parseTime(value: string): number {
    const [hours, minutes] = value.split(':').map(Number);
    return hours * 60 + minutes;
  }

  ngOnChanges(changes: SimpleChanges): void {
    if (changes['date'] || changes['bookings']) {
      this.checkTimeConflict();
      // The times stay (they may have been chosen before the day); taken ones show as an error.
      this.emitRange();
    }
  }

  /**
   * Every start of the slot grid. Before a day is chosen all can be picked; with a day, those too
   * soon or in a booking (with its break) are greyed out.
   */
  get startOptions(): TimeOption[] {
    if (!this.rules) return [];
    const step = this.rules.slotMinutes;
    const options: TimeOption[] = [];
    for (let m = 0; m + step < DAY_MINUTES; m += step) {
      const taken = !!this.date && (this.tooSoonAt(this.at(m)) || this.blocked(this.at(m), this.at(m + step)));
      options.push({ label: this.label(m), value: m, disabled: taken });
    }
    return options;
  }

  /** Ends after the chosen start; with a day, those past the next booking (with its break) are greyed out. */
  get endOptions(): TimeOption[] {
    if (!this.rules || !this.startTime) return [];
    const step = this.rules.slotMinutes;
    const start = this.minutesOf(this.startTime);
    const options: TimeOption[] = [];
    let free = true;
    for (let m = start + step; m < DAY_MINUTES; m += step) {
      free = free && !(this.date && this.blocked(this.at(start), this.at(m)));
      options.push({ label: this.label(m), value: m, disabled: !free });
    }
    return options;
  }

  get hasFreeStart(): boolean {
    return this.startOptions.some(o => !o.disabled);
  }

  /** The chosen times are taken or too soon on the chosen day. */
  get chosenTimeTaken(): boolean {
    return !!this.date && !!this.startTime && !!this.endTime && (this.hasTimeConflict || this.isTooSoon());
  }

  get startMinutes(): number | null {
    return this.startTime ? this.minutesOf(this.startTime) : null;
  }

  get endMinutes(): number | null {
    return this.endTime ? this.minutesOf(this.endTime) : null;
  }

  /** A start picks the usual length right away (as far as it is free); the end can then be changed. */
  selectStart(minutes: number | null): void {
    this.startTime = minutes == null ? null : this.at(minutes);
    const ends = this.endOptions.filter(o => !o.disabled);
    const end = this.endMinutes;
    if (this.startTime && (end == null || !ends.some(o => o.value === end))) {
      const wanted = this.minutesOf(this.startTime) + this.defaultLength();
      const fitting = ends.filter(o => o.value <= wanted);
      this.endTime = fitting.length ? this.at(fitting[fitting.length - 1].value) : (ends.length ? this.at(ends[0].value) : null);
    }
    if (!this.startTime) this.endTime = null;
    this.checkTimeConflict();
    this.emitRange();
  }

  selectEnd(minutes: number | null): void {
    this.endTime = minutes == null ? null : this.at(minutes);
    this.checkTimeConflict();
    this.emitRange();
  }

  private emitRange(): void {
    this.rangeChange.emit(this.canBook() ? { startTime: this.startTime!, endTime: this.endTime! } : null);
  }

  /** The preselected range's length (defaultStart to defaultEnd), at least one slot. */
  private defaultLength(): number {
    const rules = this.rules!;
    const [sh, sm] = rules.defaultStart.split(':').map(Number);
    const [eh, em] = rules.defaultEnd.split(':').map(Number);
    return Math.max(rules.slotMinutes, (eh * 60 + em) - (sh * 60 + sm));
  }

  /** That time on the chosen day (today while none is chosen: only the time of day counts then). */
  private at(minutes: number): Date {
    const d = this.date ? new Date(this.date) : new Date();
    d.setHours(Math.floor(minutes / 60), minutes % 60, 0, 0);
    return d;
  }

  private minutesOf(time: Date): number {
    return time.getHours() * 60 + time.getMinutes();
  }

  private label(minutes: number): string {
    return `${String(Math.floor(minutes / 60)).padStart(2, '0')}:${String(minutes % 60).padStart(2, '0')}`;
  }

  private tooSoonAt(start: Date): boolean {
    const earliest = this.rulesService.earliestStart();
    return !earliest || start.getTime() < earliest.getTime();
  }

  /** [start, end) overlaps a booking of that day including its breaks. */
  private blocked(start: Date, end: Date): boolean {
    const day = toIsoDate(this.date!);
    return this.bookings
      .filter(b => toIsoDate(new Date(b.date)) === day)
      .some(b => {
        const range = this.rulesService.blockedRange(new Date(b.startTime), new Date(b.endTime));
        return start < range.end && end > range.start;
      });
  }

  canBook(): boolean {
    return (
      this.date !== null &&
      !this.isDisabledDate(this.date) &&
      this.startTime !== null &&
      this.endTime !== null &&
      this.rules !== null &&
      this.startTime < this.endTime &&
      !this.isTooSoon() &&
      !this.hasTimeConflict
    );
  }

  public checkTimeConflict(): void {
    if (!this.date || !this.startTime || !this.endTime) {
      this.hasTimeConflict = false;
      return;
    }

    const selectedStart = this.combineDateAndTime(
      this.date,
      this.startTime
    );

    const selectedEnd = this.combineDateAndTime(
      this.date,
      this.endTime
    );

    if (selectedEnd <= selectedStart) {
      this.hasTimeConflict = false;
      return;
    }

    const selectedDateIso = toIsoDate(this.date);

    this.hasTimeConflict = this.bookings
      .filter(b => {
        const bookingIso = toIsoDate(new Date(b.date));
        const sameDate = bookingIso === selectedDateIso;
        return sameDate;
      })
      .some(b => {
        // The booking with its breaks before and after.
        const blocked = this.rulesService.blockedRange(new Date(b.startTime), new Date(b.endTime));
        return selectedStart < blocked.end && selectedEnd > blocked.start;
      });
  }

  /** The start lies before the cut-off (bookingLeadMinutes from now). */
  isTooSoon(): boolean {
    if (!this.date || !this.startTime) return true;
    const earliest = this.rulesService.earliestStart();
    if (!earliest) return true;
    return this.combineDateAndTime(this.date, this.startTime).getTime() < earliest.getTime();
  }

  private combineDateAndTime(date: Date, time: Date): Date {
    const result = new Date(date);
    result.setHours(
      time.getHours(),
      time.getMinutes(),
      0,
      0
    );
    return result;
  }

  /** Checks that the end time is after the start time */
  isEndTimeValid(): boolean {
    if (!this.startTime || !this.endTime) return true;
    return this.endTime > this.startTime;
  }

  /** Rounds to the nearest slot of the backend's grid (15 minutes by default). */
  normalizeToSlot(date: Date | null): Date | null {
    if (!date || !this.rules) return date;
    const step = this.rules.slotMinutes;
    const minutes = date.getMinutes();
    const remainder = minutes % step;
    const roundedMinutes = remainder < step / 2 ? minutes - remainder : minutes + (step - remainder);
    const normalized = new Date(date);
    normalized.setMinutes(roundedMinutes);
    normalized.setSeconds(0);
    normalized.setMilliseconds(0);
    return normalized;
  }

  setDefaultTime(type: 'start' | 'end'): void {
    if (!this.rules) return;
    const defaultDateStart = this.timeOfDay(this.rules.defaultStart);
    const defaultDateEnd = this.timeOfDay(this.rules.defaultEnd);

    let changed = false;

    if (type === 'start' && !this.startTime) {
      this.startTime = new Date(defaultDateStart);
      changed = true;
    }

    if (type === 'end' && !this.endTime) {
      this.endTime = new Date(defaultDateEnd);
      changed = true;
    }

    if (changed) {
      this.checkTimeConflict();
    }
  }

  /** Checks whether the date is blocked */
  private isDisabledDate(date: Date): boolean {
    return this.disabledDates.some(d => this.sameDate(d, date));
  }

  /** Compares two dates by day, month and year */
  private sameDate(a: Date, b: Date): boolean {
    return a.getDate() === b.getDate() && a.getMonth() === b.getMonth() && a.getFullYear() === b.getFullYear();
  }

  /** Resets the time selection after a successful booking */
  /** After a booking: nothing chosen again. */
  reset(): void {
    this.startTime = null;
    this.endTime = null;
    this.hasTimeConflict = false;
    this.rangeChange.emit(null);
  }

  /** Today at `HH:mm`. */
  private timeOfDay(value: string): Date {
    const [hours, minutes] = value.split(':').map(Number);
    const date = new Date();
    date.setHours(hours, minutes, 0, 0);
    return date;
  }
}

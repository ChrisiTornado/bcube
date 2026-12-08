import { formatDuration, formatEuro, priceForMinutes } from '@shared/util/money.util';
import { Component, EventEmitter, Input, OnChanges, Output, SimpleChanges, ChangeDetectionStrategy, inject } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { DatePickerModule } from 'primeng/datepicker';
import { ButtonModule } from 'primeng/button';
import { BookedSlot } from '@models/booked-slot.model';
import { toIsoDate } from '@shared/util/booking-time.util';
import { RulesService } from '@core/services/rules.service';

@Component({
    selector: 'app-booking-time-picker',
    imports: [FormsModule, DatePickerModule, ButtonModule],
    templateUrl: './booking-time-picker.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './booking-time-picker.component.css'
})
export class BookingTimePickerComponent implements OnChanges {
  @Input() date: Date | null = null;
  @Input() bookings: BookedSlot[] = [];
  @Input() disabledDates: Date[] = [];
  /** For the price preview under the times (vouchers come in the payment step). */
  @Input() hourlyRateCents: number | null = null;

  @Output() bookRequested = new EventEmitter<{ startTime: Date; endTime: Date }>();

  startTime: Date | null = null;
  endTime: Date | null = null;
  hasTimeConflict = false;

  /** Slot grid, preselected range, cut-off and break come from booking-service (GET /api/bookings/rules). */
  private readonly rulesService = inject(RulesService);
  readonly rules = this.rulesService.booking;

  ngOnChanges(changes: SimpleChanges): void {
    if (changes['date'] || changes['bookings']) {
      this.checkTimeConflict();
    }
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

  /** "3 Std. · € 45,00" for a valid range, else null. */
  get priceSummary(): string | null {
    if (!this.startTime || !this.endTime || this.endTime <= this.startTime || this.hourlyRateCents == null) return null;
    const minutes = Math.round((this.endTime.getTime() - this.startTime.getTime()) / 60000);
    return `${formatDuration(minutes)} · ${formatEuro(priceForMinutes(this.hourlyRateCents, minutes))}`;
  }

  requestBooking(): void {
    if (!this.startTime || !this.endTime) {
      return;
    }

    this.bookRequested.emit({ startTime: this.startTime, endTime: this.endTime });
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
  reset(): void {
    this.startTime = null;
    this.endTime = null;
    this.hasTimeConflict = false;
  }

  /** Today at `HH:mm`. */
  private timeOfDay(value: string): Date {
    const [hours, minutes] = value.split(':').map(Number);
    const date = new Date();
    date.setHours(hours, minutes, 0, 0);
    return date;
  }
}

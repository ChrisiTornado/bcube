import { appLocale } from '@core/i18n/language';
import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { Router } from '@angular/router';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { MessageService } from 'primeng/api';
import { HttpErrorResponse } from '@angular/common/http';
import { AuthService } from '@core/services/auth.service';
import { BookingService } from '@features/bookings/booking.service';
import { Booking } from '@models/booking.model';
import { FullCalendarModule } from '@fullcalendar/angular';
// v7 final moved the dayGrid/interaction plugins from standalone @fullcalendar/daygrid and
// @fullcalendar/interaction packages to sub-path exports of @fullcalendar/angular itself.
import dayGridPlugin from '@fullcalendar/angular/daygrid';
// @fullcalendar/core@7.x ships a broken (empty) index.d.ts upstream - confirmed across
// every published 7.x release (7.0.0-7.1.0-alpha.0). Falling back to `any` for its types
// here until that's fixed upstream; the runtime behavior is unaffected.
type CalendarOptions = any;
type DatesSetArg = any;
type EventInput = any;
import interactionPlugin from '@fullcalendar/angular/interaction';
// v7 pulled theming out of the core into its own plugin - without this, the calendar renders
// with hashed-but-unstyled classes even though the theme's CSS is loaded via angular.json.
import themePlugin from '@fullcalendar/angular/themes/classic';
import { User } from '@models/user.model';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { BookingStatus } from '@models/booking-status.model';
import { getBookingStatusLabel, isActiveVisit } from '@shared/util/booking-status.util';
import { toIsoDate, formatBookingTimeRange as formatBookingTimeRangeUtil } from '@shared/util/booking-time.util';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { buildBaseCalendarOptions } from '@shared/util/calendar-options.util';

@Component({
    selector: 'app-calendar-view',
    imports: [CommonModule,
        FormsModule,
        ButtonModule,
        FullCalendarModule,
        LoadingSpinnerComponent
    ],
    templateUrl: './calendar-view.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './calendar-view.component.css'
})
export class CalendarViewComponent implements OnInit {
  readonly bookingStatus = BookingStatus;
  selectedDate: string | null = null;
  displayedMonth: Date = this.startOfMonth(new Date());
  selectedDayBookings: Booking[] = [];
  /** Days with a booking -> true when at least one of them is still ahead (not done). Drives the dots. */
  private bookedDays = new Map<string, boolean>();
  isLoading = true;
  isGuest = false;
  /** Admins see every user's sessions, with the person's name. */
  isAdmin = false;
  emptyStateMode: 'day' | 'month' = 'day';

  constructor(
    private router: Router,
    private authService: AuthService,
    private bookingService: BookingService,
    private messageService: MessageService
  ) { }

  calendarPlugins = [dayGridPlugin, interactionPlugin, themePlugin];
  calendarEvents: EventInput[] = [];
  bookings: Booking[] = [];

  user: User | null = null;

  calendarOptions: CalendarOptions = this.buildCalendarOptions();

  ngOnInit(): void {
    // Guests can open this tab from the public shell, but there are no "own" sessions to show -
    // the template renders a sign-in prompt instead, so nothing is requested from the API.
    this.isGuest = !this.authService.isAuthenticated();
    if (this.isGuest) {
      this.isLoading = false;
      return;
    }

    this.user = this.authService.getUser();

    this.isAdmin = this.authService.isAdmin(this.user);
    const load = this.isAdmin
      ? this.bookingService.getAllBookings()
      : this.bookingService.getAllBookingsByUserId(+this.user!.id, 50);

    load.subscribe(bookings => {
      this.bookings = bookings.filter(b => b.status === BookingStatus.CONFIRMED || b.status === BookingStatus.DONE);
      this.markCalendarDates();

      this.bookedDays = this.collectBookedDays();
      this.applyMonthSelection(this.displayedMonth);
      this.refreshCalendarOptions();

      this.isLoading = false;
    }, (err: HttpErrorResponse) => {
      this.isLoading = false;
      this.messageService.add({
        key: 'main',
        severity: 'error',
        summary: $localize`Fehler`,
        detail: extractErrorMessage(err, $localize`Buchungen konnten nicht geladen werden.`)
      });
    });
  }

  goToAuth(page: 'login' | 'register'): void {
    this.router.navigate([`/${page}`], { queryParams: { returnUrl: this.router.url } });
  }

  navigateToAllBookings(): void {
    this.router.navigate([getDashboardPath(this.isAdmin, 'bookings')], {
      state: { returnUrl: this.router.url }
    });
  }

  selectDate(dateStr: string): void {
    if (this.selectedDate === dateStr) {
      this.applyMonthSelection(this.displayedMonth);
      this.refreshCalendarOptions();
      return;
    }

    this.selectedDate = dateStr;
    this.selectedDayBookings = this.bookings
      .filter(booking => toIsoDate(booking.date) === dateStr)
      .sort((a, b) => a.startTime.localeCompare(b.startTime));
    this.emptyStateMode = 'day';
    this.refreshCalendarOptions();
  }

  getSelectedDateLabel(): string {
    if (this.emptyStateMode === 'month') {
      return this.formatMonthLabel(this.displayedMonth);
    }

    if (!this.selectedDate) {
      return $localize`Kein Tag ausgewählt`;
    }

    return this.formatDisplayDate(new Date(this.selectedDate));
  }

  get emptyStateMessage(): string {
    if (this.emptyStateMode === 'month') {
      return $localize`In diesem Monat gibt es keine geplanten oder abgeschlossenen Cube-Sessions.`;
    }

    return $localize`Für diesen Tag gibt es keine geplanten oder abgeschlossenen Cube-Sessions.`;
  }

  getStatusLabel(status: BookingStatus, booking?: Booking): string {
    return getBookingStatusLabel(status, booking);
  }

  isActive(booking: { status: string; checkedInAt?: string | null; checkedOutAt?: string | null }): boolean {
    return isActiveVisit(booking.status, booking);
  }

  isDoneBooking(booking: Booking): boolean {
    return booking.status === BookingStatus.DONE;
  }

  personName(booking: Booking): string {
    const user = booking.user;
    if (!user) return $localize`Konto gelöscht`;
    return [user.firstName, user.lastName].filter(Boolean).join(' ') || user.email;
  }

  showBookingDetails(booking: Booking): void {
    this.router.navigate([getDashboardPath(this.isAdmin, 'booking-details', booking.id)], {
      state: { returnUrl: this.router.url }
    });
  }

  private refreshCalendarOptions(): void {
    this.calendarOptions = this.buildCalendarOptions();
  }

  /** Shared FullCalendar config for both the initial field value and every re-render after a data/month change. */
  protected buildCalendarOptions(): CalendarOptions {
    return {
      // No event bars: a day with sessions gets a dot (see dayCellClasses), the sessions of the chosen
      // day are listed beside / below the calendar.
      ...buildBaseCalendarOptions(this.calendarPlugins, []),
      // Fill the shell instead of deriving the height from the width (FullCalendar's default),
      // which made the month grid taller than the panel on wide screens.
      height: '100%',
      dayCellClass: (arg: any) => this.dayCellClasses(arg.date),
      moreLinkClass: () => 'bcube-more-link',
      popoverClass: 'bcube-popover',
      buttonClass: () => 'bcube-nav-btn',
      buttonGroupClass: () => 'bcube-nav-group',
      datesSet: (info: any) => this.handleMonthChange(info),
      moreLinkClick: (info: any) => {
        this.selectDate(toIsoDate(info.date));
        return 'popover';
      },
      dateClick: (info: any) => this.selectDate(info.dateStr)
    };
  }

  private handleMonthChange(info: DatesSetArg): void {
    const nextMonth = this.startOfMonth(info.view.currentStart ?? info.start);
    const currentMonth = this.startOfMonth(this.displayedMonth);

    if (this.isSameMonth(nextMonth, currentMonth)) {
      return;
    }

    this.displayedMonth = nextMonth;
    this.applyMonthSelection(nextMonth);
    this.refreshCalendarOptions();
  }

  /** Shows every booking of the given month in the side list with no day cell highlighted. */
  private applyMonthSelection(month: Date): void {
    this.selectedDate = null;
    this.selectedDayBookings = this.bookings
      .filter(booking => this.isSameMonth(new Date(toIsoDate(booking.date)), month))
      .sort((a, b) => toIsoDate(a.date).localeCompare(toIsoDate(b.date)) || a.startTime.localeCompare(b.startTime));
    this.emptyStateMode = 'month';
  }

  private collectBookedDays(): Map<string, boolean> {
    const days = new Map<string, boolean>();
    for (const booking of this.bookings) {
      const day = toIsoDate(booking.date);
      days.set(day, (days.get(day) ?? false) || booking.status !== BookingStatus.DONE);
    }
    return days;
  }

  /**
   * Classes of a day cell: the chosen day, and a dot for a day with sessions (orange when one is
   * still ahead, grey when all are done). Free days get no dot.
   */
  protected dayCellClasses(date: Date): string {
    const day = toIsoDate(date);
    const classes: string[] = [];
    if (this.selectedDate === day) classes.push('fc-day-selected');
    const ahead = this.bookedDays.get(day);
    if (ahead !== undefined) classes.push(ahead ? 'bcube-day-booked' : 'bcube-day-done');
    if (this.bookings.some(b => this.isActive(b) && toIsoDate(b.date) === day)) classes.push('bcube-day-active');
    return classes.join(' ');
  }

  /** "8. Dezember 2026" / "8 December 2026", in the page's language. */
  private formatDisplayDate(value: Date): string {
    return new Intl.DateTimeFormat(appLocale(), { day: 'numeric', month: 'long', year: 'numeric' }).format(value);
  }

  /** "Dezember 2026" / "December 2026". */
  private formatMonthLabel(value: Date): string {
    return new Intl.DateTimeFormat(appLocale(), { month: 'long', year: 'numeric' }).format(value);
  }

  private startOfDay(value: Date): Date {
    const normalized = new Date(value);
    normalized.setHours(0, 0, 0, 0);
    return normalized;
  }

  private startOfMonth(value: Date): Date {
    const normalized = this.startOfDay(value);
    normalized.setDate(1);
    return normalized;
  }

  private isSameMonth(lhs: Date, rhs: Date): boolean {
    return lhs.getFullYear() === rhs.getFullYear() && lhs.getMonth() === rhs.getMonth();
  }

  formatBookingTimeRange(booking: Booking): string {
    return formatBookingTimeRangeUtil(booking.startTime, booking.endTime);
  }

  markCalendarDates(): void {
    const bookingsByDate = new Map<string, Booking[]>();

    for (const booking of this.bookings) {
      const dateStr = booking.date;
      if (!bookingsByDate.has(dateStr)) {
        bookingsByDate.set(dateStr, []);
      }
      bookingsByDate.get(dateStr)!.push(booking);
    }

    this.calendarEvents = [];

    bookingsByDate.forEach((bookingsOnDate, dateStr) => {
      const totalMinutes = 24 * 60;
      let bookedMinutes = 0;

      for (const b of bookingsOnDate) {
        const [startH, startM] = b.startTime.split(':').map(Number);
        const [endH, endM] = b.endTime.split(':').map(Number);
        bookedMinutes += (endH * 60 + endM) - (startH * 60 + startM);
      }

      const ratio = bookedMinutes / totalMinutes;
      const dateObj = new Date(dateStr); // works for ISO dates
      if (Number.isNaN(dateObj.getTime())) {
        console.warn('Invalid date:', dateStr);
        return;
      }
      const isoDate = toIsoDate(dateObj);

      // Every single booking (events)
      for (const b of bookingsOnDate) {
        this.calendarEvents.push({
          title: this.formatBookingTimeRange(b),
          date: isoDate,
          color: '#ffa722',
          textColor: '#111111',
          borderColor: '#ffa722'
        });
      }

      // Background shading for fully booked days
      if (ratio >= 0.95) {
        this.calendarEvents.push({
          start: isoDate,
          display: 'background',
          color: 'rgba(167, 176, 194, 0.16)',
        });
      }
    });
  }


}

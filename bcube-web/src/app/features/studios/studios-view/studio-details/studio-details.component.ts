import { Component, OnInit, ViewChild, ChangeDetectionStrategy } from '@angular/core';
import { ActivatedRoute, Router } from '@angular/router';
import { CommonModule } from '@angular/common';
import { ButtonModule } from 'primeng/button';
import { finalize } from 'rxjs';
import { HttpErrorResponse } from '@angular/common/http';
import { AuthService } from '@core/services/auth.service';
import { StudioService } from '@features/studios/studio.service';
import { BookingService } from '@features/bookings/booking.service';
import { MessageService } from 'primeng/api';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { FullCalendarModule } from '@fullcalendar/angular';
// v7 final moved the dayGrid/interaction plugins from standalone @fullcalendar/daygrid and
// @fullcalendar/interaction packages to sub-path exports of @fullcalendar/angular itself.
import dayGridPlugin from '@fullcalendar/angular/daygrid';
import interactionPlugin from '@fullcalendar/angular/interaction';
// v7 pulled theming out of the core into its own plugin - without this, the calendar renders
// with hashed-but-unstyled classes even though the theme's CSS is loaded via angular.json.
import themePlugin from '@fullcalendar/angular/themes/classic';
// @fullcalendar/core@7.x ships a broken (empty) index.d.ts upstream - confirmed across
// every published 7.x release (7.0.0-7.1.0-alpha.0), which also breaks @fullcalendar/interaction's
// re-exported types. Falling back to `any` until that's fixed upstream; runtime is unaffected.
type DateClickArg = any;
type CalendarOptions = any;
type EventInput = any;
import { Studio } from '@models/studio.model';
import { BookedSlot } from '@models/booked-slot.model';
import { BookingStatus } from '@models/booking-status.model';
import { CreateBookingRequest } from '@models/requests/booking/create-booking-request';
import { UpdateStudioComponent } from '@features/studios/studios-view/update-studio/update-studio.component';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { toIsoDate, formatBookingTime, formatBookingTimeRange as formatBookingTimeRangeUtil, formatTimeOfDay } from '@shared/util/booking-time.util';
import { buildBaseCalendarOptions } from '@shared/util/calendar-options.util';
import { MarkdownPipe } from '@shared/util/markdown.pipe';
import { StudioGalleryComponent } from '@features/studios/studios-view/studio-details/studio-gallery/studio-gallery.component';
import { BookingTimePickerComponent } from '@features/studios/studios-view/studio-details/booking-time-picker/booking-time-picker.component';
import { BookingPaymentStepComponent } from '@features/payments/booking-payment-step/booking-payment-step.component';
import { BookingDetailsResponse } from '@models/responses/booking/booking-details-response';
import { getDashboardPath } from '@shared/util/dashboard-path.util';

import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { RulesService } from '@core/services/rules.service';
@Component({
    selector: 'app-studio-details',
    imports: [BackButtonComponent, 
        CommonModule,
        ButtonModule,
        LoadingSpinnerComponent,
        FullCalendarModule,
        UpdateStudioComponent,
        MarkdownPipe,
        StudioGalleryComponent,
        BookingTimePickerComponent,
        BookingPaymentStepComponent
    ],
    templateUrl: './studio-details.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './studio-details.component.css'
})
export class StudioDetailsComponent implements OnInit {
  private readonly blockingStatuses = new Set([BookingStatus.CONFIRMED, BookingStatus.PENDING, BookingStatus.DONE]);

  @ViewChild(BookingTimePickerComponent) picker?: BookingTimePickerComponent;

  // === Properties ===
  studio: Studio | null = null;
  isUser = false;
  /**
   * The equipment in the rules' category order, with the rules' labels (an unknown key, e.g. from
   * a newer backend, goes to the end under its key).
   */
  get equipmentGroups(): { label: string; names: string[] }[] {
    const items = this.studio?.equipment ?? [];
    if (!items.length) return [];
    const categories = this.rulesService.studio?.equipmentCategories ?? [];
    const order = new Map(categories.map((category, index) => [category.key, index]));
    const groups = new Map<string, string[]>();
    for (const item of items) {
      groups.set(item.category, [...(groups.get(item.category) ?? []), item.name]);
    }
    return [...groups.entries()]
      .sort(([a], [b]) => (order.get(a) ?? 999) - (order.get(b) ?? 999))
      .map(([key, names]) => ({ label: categories.find(category => category.key === key)?.label ?? key, names }));
  }

  isAdmin = false;
  isGuest = false;
  private returnUrl?: string;
  loadError = false;
  date: Date | null = null;

  // Payment step state - replaces the old Ja/Abbrechen confirm dialog. Non-null pendingBookingTimes
  // swaps the time picker for <app-booking-payment-step> in the template.
  pendingBookingTimes: { startTime: Date; endTime: Date } | null = null;
  pendingBooking: BookingDetailsResponse | null = null;
  creatingBooking = false;

  bookings: BookedSlot[] = [];
  disabledDates: Date[] = [];

  calendarPlugins = [dayGridPlugin, interactionPlugin, themePlugin];
  calendarEvents: EventInput[] = [];

  calendarOptions: CalendarOptions = this.buildCalendarOptions(this.calendarEvents);

  loading$ = this.studioService.loading$;

  constructor(
    private router: Router,
    private route: ActivatedRoute,
    private studioService: StudioService,
    private authService: AuthService,
    private bookingService: BookingService,
    private messageService: MessageService,
    private rulesService: RulesService
  ) { }

  /** Number of equipment items (shown as a fact next to capacity and size). */
  get equipmentCount(): number {
    return this.studio?.equipment?.length ?? 0;
  }

  /** For admins: which of the details customers see are still empty. */
  get missingDetails(): string[] {
    const s = this.studio;
    if (!s) return [];
    return [
      !s.equipment?.length && 'Ausstattung',
      !s.capacity && 'Kapazität',
      !s.sizeSqm && 'Größe',
      !s.houseRules && 'Hausregeln',
      !s.accessInstructions && 'Zugang'
    ].filter((label): label is string => !!label);
  }

  get currentUserId(): number {
    return this.authService.getUser()!.id;
  }

  // === Lifecycle ===

  /** Initialisiert Studio-Details, Kalender und Buchungen */
  ngOnInit(): void {
    this.isUser = this.authService.isUser();
    this.isAdmin = this.authService.isAdmin();
    this.isGuest = !this.authService.isAuthenticated();
    this.returnUrl = history.state?.returnUrl;

    const studioId = this.route.snapshot.paramMap.get('id');
    if (studioId) {
      this.loadStudio(+studioId);
      this.loadBookings(+studioId);
    }
  }

  /** Lädt die Studio-Detaildaten; setzt bei Fehlschlag einen Fehlerzustand statt einer leeren Seite */
  loadStudio(studioId: number): void {
    this.loadError = false;
    this.studioService.getStudioById(studioId).subscribe({
      next: (data) => (this.studio = data),
      error: (err: HttpErrorResponse) => {
        this.loadError = true;
        this.messageService.add({
          key: 'main',
          severity: 'error',
          summary: 'Fehler',
          detail: extractErrorMessage(err, 'Cube konnte nicht geladen werden.')
        });
      }
    });
  }

  /** Erneuter Ladeversuch nach einem Fehler */
  retryLoadStudio(): void {
    const studioId = this.route.snapshot.paramMap.get('id');
    if (studioId) {
      this.loadStudio(+studioId);
    }
  }

  // === Data loading ===

  /** Lädt die belegten Zeiten (öffentlich, ohne Nutzerdaten) für das aktuelle Studio und baut den Kalender */
  private loadBookings(studioId: number): void {
    this.bookingService.getBookedSlotsByStudioId(studioId).subscribe({
      next: (bookings) => {
        this.bookings = bookings.filter(b => this.blockingStatuses.has(b.status));
        this.markCalendarDates();

        // Shown with the breaks before and after: exactly the time that cannot be booked.
        const events = this.bookings.map(b => ({
          title: this.blockedLabel(b),
          date: toIsoDate(new Date(b.date)),
          color: '#ffa722',
          contrastColor: '#111111',
          className: 'calendar-event-confirmed'
        }));

        const today = new Date();
        const lastDay = this.rulesService.lastBookableDay(today);
        // Bookable days: today up to the booking horizon (end is exclusive in FullCalendar).
        this.calendarOptions = this.buildCalendarOptions(
          events,
          this.isAdmin
            ? undefined
            : {
                start: toIsoDate(today),
                ...(lastDay && { end: toIsoDate(new Date(lastDay.getFullYear(), lastDay.getMonth(), lastDay.getDate() + 1)) })
              }
        );
      },
      // Bestehende Buchungen sind hier sicherheitsrelevant (Konfliktprüfung im Zeit-Picker) -
      // bei einem Ladefehler muss das sichtbar sein, statt stillschweigend mit leeren Daten weiterzulaufen.
      error: (err: HttpErrorResponse) => {
        this.messageService.add({
          key: 'main',
          severity: 'error',
          summary: 'Fehler',
          detail: extractErrorMessage(err, 'Bestehende Buchungen konnten nicht geladen werden.')
        });
      }
    });
  }

  // === Calendar interaction ===

  /** Shared FullCalendar config for both the initial field value and every rebuild after a data/date change. */
  private buildCalendarOptions(events: EventInput[], validRangeStart?: { start: string; end?: string }): CalendarOptions {
    return {
      ...buildBaseCalendarOptions(this.calendarPlugins, events),
      // Compact: sits in the sidebar next to the booking form.
      dayMaxEvents: 1,
      aspectRatio: 1.05,
      dayCellClass: (arg: any) => this.date && toIsoDate(this.date) === toIsoDate(arg.date) ? 'fc-day-selected' : '',
      moreLinkClass: () => 'bcube-more-link',
      popoverClass: 'bcube-popover',
      buttonClass: () => 'bcube-nav-btn',
      buttonGroupClass: () => 'bcube-nav-group',
      moreLinkContent: (arg: any) => ({ html: `+${arg.num}` }),
      moreLinkClick: 'popover',
      dateClick: this.handleDateClick.bind(this),
      ...(validRangeStart && { validRange: validRangeStart })
    };
  }

  /** Wird ausgelöst, wenn ein Datum im Kalender angeklickt wird */
  handleDateClick(arg: DateClickArg): void {
    const clickedDate = new Date(arg.dateStr);
    this.date = clickedDate;

    this.calendarOptions = {
      ...this.calendarOptions,
      dayMaxEvents: 1,
      moreLinkContent: (arg: any) => ({ html: `+${arg.num}` }),
      moreLinkClick: 'popover',
      dayCellClass: (cellArg: any) => this.date && toIsoDate(this.date) === toIsoDate(cellArg.date) ? 'fc-day-selected' : ''
    };
  }

  /** Markiert Tage im Kalender, die bereits voll oder teilweise gebucht sind */
  private markCalendarDates(): void {
    const bookingsByDate = new Map<string, BookedSlot[]>();

    for (const booking of this.bookings) {
      const dateStr = booking.date;
      if (!bookingsByDate.has(dateStr)) bookingsByDate.set(dateStr, []);
      bookingsByDate.get(dateStr)!.push(booking);
    }

    this.disabledDates = [];
    this.calendarEvents = [];

    bookingsByDate.forEach((bookingsOnDate, dateStr) => {
      const totalMinutes = 24 * 60;
      let bookedMinutes = 0;

      // startTime/endTime are instants; the breaks count as taken too.
      for (const b of bookingsOnDate) {
        const blocked = this.rulesService.blockedRange(new Date(b.startTime), new Date(b.endTime));
        bookedMinutes += (blocked.end.getTime() - blocked.start.getTime()) / 60_000;
      }

      const ratio = bookedMinutes / totalMinutes;
      const dateObj = new Date(dateStr);
      if (isNaN(dateObj.getTime())) return;

      const isoDate = toIsoDate(dateObj);

      for (const b of bookingsOnDate) {
        this.calendarEvents.push({
          title: this.blockedLabel(b),
          date: isoDate,
          color: '#ffa722',
          textColor: '#111111',
          borderColor: '#ffa722'
        });
      }

      if (ratio >= 0.95) {
        this.disabledDates.push(dateObj);
        this.calendarEvents.push({
          start: isoDate,
          display: 'background',
          color: 'rgba(167, 176, 194, 0.16)'
        });
      }
    });
  }

  /** `HH:mm – HH:mm` of a booking with its breaks. */
  private blockedLabel(slot: BookedSlot): string {
    const blocked = this.rulesService.blockedRange(new Date(slot.startTime), new Date(slot.endTime));
    return `${formatTimeOfDay(blocked.start)} – ${formatTimeOfDay(blocked.end)}`;
  }

  /** Minutes kept free before and after every booking, for the calendar hint. */
  get breakMinutes(): number {
    return this.rulesService.booking?.breakMinutes ?? 0;
  }

  // === Booking actions ===

  /** Zeigt den Zahlungsschritt anstelle des Zeit-Pickers - der Zahlungsschritt selbst ist die Bestätigung */
  startPaymentFlow(times: { startTime: Date; endTime: Date }): void {
    this.pendingBookingTimes = times;
    this.pendingBooking = null;
  }

  /** Erstellt die Buchung; bei sofortiger Bestätigung (kein clientSecret) direkt abschließen, sonst Kartenschritt zeigen */
  createPendingBooking(voucherCode?: string): void {
    if (!this.date || !this.pendingBookingTimes) return;

    const times = this.pendingBookingTimes;
    this.creatingBooking = true;

    const payload: CreateBookingRequest = {
      userID: this.authService.getUser()!.id,
      studioID: this.studio!.id,
      smartlockID: this.studio!.smartlockId,
      date: this.formatDateVienna(this.date),
      startTime: this.formatTimeVienna(times.startTime),
      endTime: this.formatTimeVienna(times.endTime),
      ...(voucherCode ? { voucherCode } : {})
    };

    this.bookingService.create(payload)
      .pipe(finalize(() => this.creatingBooking = false))
      .subscribe({
        next: (res) => {
          if (res.data.clientSecret) {
            this.pendingBooking = res.data;
            return;
          }
          this.finishBooking(res.data.id, res.message);
        },
        error: (err: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: 'Fehler',
            detail: extractErrorMessage(err, 'Buchung fehlgeschlagen.')
          });
        }
      });
  }

  /** Zahlung von Stripe bestätigt und per Poll als CONFIRMED erkannt */
  onPaymentConfirmed(bookingId: number): void {
    this.finishBooking(bookingId, 'Buchung erfolgreich bestätigt');
  }

  /** Zahlung abgelehnt oder Bestätigung fehlgeschlagen - Kartenschritt bleibt sichtbar, damit der Nutzer erneut versuchen kann */
  onPaymentFailed(message: string): void {
    this.messageService.add({
      key: 'main',
      severity: 'error',
      summary: 'Fehler',
      detail: message
    });
  }

  /** Bricht den Zahlungsschritt ab und kehrt zum Zeit-Picker zurück */
  cancelPaymentFlow(): void {
    this.pendingBookingTimes = null;
    this.pendingBooking = null;
  }

  /** Gemeinsamer Abschluss für den sofortigen und den kartenbasierten Buchungspfad */
  private finishBooking(bookingId: number, message: string): void {
    this.refreshCalendar();
    this.picker?.reset();
    this.date = null;
    this.pendingBookingTimes = null;
    this.pendingBooking = null;

    this.messageService.add({
      key: 'main',
      severity: 'success',
      summary: 'Erfolg',
      detail: message
    });
    this.router.navigate(
      [getDashboardPath(false, 'booking-details', bookingId)],
      { state: { returnUrl: this.router.url } }
    );
  }

  /** Lädt den Kalender nach erfolgreicher Buchung neu */
  private refreshCalendar(): void {
    const studioId = this.route.snapshot.paramMap.get('id');
    if (studioId) this.loadBookings(+studioId);
  }

  // === Navigation & UI ===

  /** Zur Anmeldung bzw. Registrierung - danach geht es zurück auf genau diese Detailseite */
  goToAuth(page: 'login' | 'register'): void {
    this.router.navigate([`/${page}`], { queryParams: { returnUrl: this.router.url } });
  }

  /** Navigiert zurück zur vorherigen Seite */
  goBack(): void {
    if (this.returnUrl) {
      this.router.navigateByUrl(this.returnUrl);
      return;
    }

    this.router.navigate([getDashboardPath(this.isAdmin, 'studios')]);
  }

  // === Helper ===

  private formatTimeVienna(date: Date): string {
    return formatTimeOfDay(date, 'Europe/Vienna');
  }

  private formatDateVienna(date: Date): string {
    const parts = new Intl.DateTimeFormat('de-AT', {
      day: '2-digit',
      month: '2-digit',
      year: 'numeric',
      timeZone: 'Europe/Vienna'
    }).formatToParts(date);
    const day = parts.find(p => p.type === 'day')!.value;
    const month = parts.find(p => p.type === 'month')!.value;
    const year = parts.find(p => p.type === 'year')!.value;
    return `${day}.${month}.${year}`;
  }

  formatSelectedDateLabel(): string {
    if (!this.date) {
      return '';
    }

    return new Intl.DateTimeFormat('de-AT', {
      weekday: 'long',
      day: '2-digit',
      month: 'long',
      year: 'numeric',
      timeZone: 'Europe/Vienna'
    }).format(this.date);
  }

  formatBookingRange(booking: BookedSlot): string {
    return formatBookingTimeRangeUtil(booking.startTime, booking.endTime, 'Europe/Vienna');
  }
}

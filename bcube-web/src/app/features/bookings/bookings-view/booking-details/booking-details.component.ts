import { formatEuro } from '@shared/util/money.util';
import { Component, OnDestroy, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { ActivatedRoute, Router } from '@angular/router';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { MessageService } from 'primeng/api';
import { HttpErrorResponse } from '@angular/common/http';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { AuthService } from '@core/services/auth.service';
import { BookingService } from '@features/bookings/booking.service';
import { BookingActionService } from '@features/bookings/booking-action.service';
import { BookingDetailsResponse } from '@models/responses/booking/booking-details-response';
import { BookingStatus } from '@models/booking-status.model';
import { getBookingStatusLabel, isActiveVisit } from '@shared/util/booking-status.util';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { PaymentService } from '@features/payments/payment.service';
import { PaymentResponse } from '@models/responses/payment/payment-response';
import { finalize, Subscription } from 'rxjs';
import { RefundPaymentComponent, refundableCents } from '@features/payments/refund-payment/refund-payment.component';

import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { RulesService } from '@core/services/rules.service';
import { ConditionReport } from '@models/requests/booking/condition-report';
import { ConditionReportDialogComponent } from '@features/bookings/condition-report/condition-report-dialog.component';
import { VisitStage, checkInOpensAt, visitStage } from '@shared/util/booking-visit.util';
@Component({
    selector: 'app-booking-details',
    imports: [BackButtonComponent, 
        CommonModule,
        FormsModule,
        ButtonModule,
        LoadingSpinnerComponent,
        RefundPaymentComponent,
        ConditionReportDialogComponent
    ],
    templateUrl: './booking-details.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './booking-details.component.css'
})
export class BookingDetailsComponent implements OnInit, OnDestroy {
  readonly bookingStatus = BookingStatus;
  isUser = false;
  booking: BookingDetailsResponse | null = null;
  loading!: boolean;
  loading$ = this.bookingService.loading$;
  loadError = false;
  private returnUrl?: string;
  private bookingId?: number;

  overlayVisible = false;
  overlayImage: string | null = null;

  payment: PaymentResponse | null = null;
  downloadingInvoice = false;

  /** Check-in / check-out report dialog (customers). */
  reportVisible = false;
  reportCheckOut = false;
  reportSaving = false;

  /** The customer's check-in step (same rules as the app); 'none' for admins or without rules. */
  get visit(): VisitStage {
    const rules = this.rulesService.booking;
    if (!this.isUser || !this.booking || !rules) return 'none';
    return visitStage(this.booking, rules, new Date());
  }

  /**
   * The check-in opens by itself once the code is entered at the door (visit gate). The button here
   * is the way out when the lock cannot report it: ten minutes into the booking.
   */
  get canCheckInByHand(): boolean {
    const b = this.booking;
    return !!b && (!!b.doorEntryAt || Date.now() >= new Date(b.startTime).getTime() + 10 * 60_000);
  }

  /** Something about getting in (code, how to get in, check-in): its own card next to the details. */
  get hasAccessInfo(): boolean {
    const b = this.booking;
    if (!b) return false;
    const pending = !b.accessCode && b.accessCodePending && (!!b.checkedInAt || b.status === 'CONFIRMED');
    return !!b.accessCode || !!pending || !!b.accessInstructions || ['upcoming', 'checkIn', 'inSession'].includes(this.visit);
  }

  get checkInOpens(): Date | null {
    const rules = this.rulesService.booking;
    return this.booking && rules ? checkInOpensAt(this.booking, rules) : null;
  }

  get maxReportImages(): number {
    return this.rulesService.booking?.incidentMaxImages ?? 0;
  }

  /** No storno once checked in (the customer has the code; the backend refuses too). */
  get canStorno(): boolean {
    return !!this.booking && this.booking.status !== BookingStatus.CANCELLED && !this.booking.checkedInAt;
  }

  openReport(checkOut: boolean): void {
    this.reportCheckOut = checkOut;
    this.reportVisible = true;
  }

  sendReport(report: ConditionReport): void {
    if (!this.booking || this.reportSaving) return;
    const call = this.reportCheckOut
      ? this.bookingService.checkOut(this.booking.id, report)
      : this.bookingService.checkIn(this.booking.id, report);
    this.reportSaving = true;
    call.pipe(finalize(() => (this.reportSaving = false))).subscribe({
      next: res => {
        this.booking = res.data;
        this.reportVisible = false;
        this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`, detail: res.message });
      },
      error: (err: HttpErrorResponse) => {
        this.messageService.add({
          key: 'main',
          severity: 'error',
          summary: $localize`Fehler`,
          detail: extractErrorMessage(err, this.reportCheckOut ? $localize`Auschecken fehlgeschlagen.` : $localize`Einchecken fehlgeschlagen.`)
        });
      }
    });
  }

  /** Admins can refund part of a paid booking without cancelling it (as in the app). */
  get canRefund(): boolean {
    return !this.isUser && !!this.payment && refundableCents(this.payment) > 0;
  }

  isActive(booking: { status: string; checkedInAt?: string | null; checkedOutAt?: string | null }): boolean {
    return isActiveVisit(booking.status, booking);
  }

  getStatusLabel(status: string): string {
    return getBookingStatusLabel(status, this.booking);
  }

  /** Base price at the studio's current rate - the historical, possibly voucher-discounted
   * amount actually charged lives in the dedicated payment history view, not here. */
  formatPrice(): string {
    if (!this.booking || !this.booking.studio) return $localize`Keine Angabe`;

    const durationHours = (new Date(this.booking.endTime).getTime() - new Date(this.booking.startTime).getTime()) / 3_600_000;
    const priceCents = Math.round((this.booking.studio.hourlyRateCents ?? 0) * durationHours);
    return formatEuro(priceCents);
  }

  constructor(
    private router: Router,
    private route: ActivatedRoute,
    private bookingActionService: BookingActionService,
    private authService: AuthService,
    private bookingService: BookingService,
    private paymentService: PaymentService,
    private messageService: MessageService,
    private rulesService: RulesService
  ) { }

  /** A check-in/-out made in the visit gate on top of this page. */
  private visitSubscription?: Subscription;

  ngOnDestroy(): void {
    this.visitSubscription?.unsubscribe();
  }

  ngOnInit(): void {
    this.visitSubscription = this.bookingService.visitDone$?.subscribe(id => {
      if (id === this.bookingId) this.loadBooking();
    });
    this.returnUrl = history.state?.returnUrl;
    this.isUser = this.authService.isUser();
    const bookingId = this.route.snapshot.paramMap.get('id');
    if (bookingId) {
      this.bookingId = +bookingId;
      this.loadBooking();
      this.loadPayment();
    }
  }

  /** Loads the payment tied to this booking - drives the "Rechnung herunterladen" button.
   *  Best-effort: no payment yet (e.g. still pending) just means the button stays hidden. */
  private loadPayment(): void {
    this.paymentService.getByBooking(this.bookingId!).subscribe({
      next: payment => (this.payment = payment),
      error: () => {}
    });
  }

  downloadInvoice(): void {
    if (!this.payment?.invoiceNumber || this.downloadingInvoice) return;

    const payment = this.payment;
    this.downloadingInvoice = true;
    this.paymentService.downloadInvoice(payment.id)
      .pipe(finalize(() => this.downloadingInvoice = false))
      .subscribe({
        next: blob => {
          const url = URL.createObjectURL(blob);
          const link = document.createElement('a');
          link.href = url;
          link.download = `${payment.invoiceNumber}.pdf`;
          link.click();
          URL.revokeObjectURL(url);
        },
        error: (err: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: $localize`Fehler`,
            detail: extractErrorMessage(err, $localize`Rechnung konnte nicht heruntergeladen werden.`)
          });
        }
      });
  }

  /** Loads the booking details; on failure shows an error state instead of an empty page */
  loadBooking(): void {
    if (!this.bookingId) {
      return;
    }

    this.loadError = false;
    this.bookingService.getBookingById(this.bookingId).subscribe({
      next: (data) => (this.booking = data),
      error: (err: HttpErrorResponse) => {
        this.loadError = true;
        this.messageService.add({
          key: 'main',
          severity: 'error',
          summary: $localize`Fehler`,
          detail: extractErrorMessage(err, $localize`Auftrag konnte nicht geladen werden.`)
        });
      }
    });
  }

  /** Retries loading after an error */
  retryLoadBooking(): void {
    this.loadBooking();
  }

  triggerStorno(): void {
    this.bookingActionService.confirmStorno(
      this.booking!,
      () => {
        this.router.navigate([getDashboardPath(!this.isUser, 'bookings')])
      },
      () => {
        // optional: onError
      },
      isLoading => (this.loading = isLoading)
    );
  }

  showOverlay(image: string) {
    this.overlayImage = image;
    this.overlayVisible = true;
  }

  hideOverlay() {
    this.overlayVisible = false;
    this.overlayImage = null;
  }

  goBack(): void {
    if (this.returnUrl) {
      this.router.navigateByUrl(this.returnUrl);
    } else {
      this.router.navigate([getDashboardPath(!this.isUser, 'bookings')]);
    }
  }
}
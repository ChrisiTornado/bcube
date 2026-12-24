import { formatDuration, formatEuro } from '@shared/util/money.util';
import { Component, EventEmitter, Input, OnChanges, OnDestroy, OnInit, Output, SimpleChanges, ChangeDetectionStrategy, inject } from '@angular/core';
import { RulesService } from '@core/services/rules.service';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { InputTextModule } from 'primeng/inputtext';
import { catchError, finalize, firstValueFrom, of, switchMap } from 'rxjs';
import { loadStripe } from '@stripe/stripe-js';
import { environment } from '@environments/environment';
import { Studio } from '@models/studio.model';
import { BookingDetailsResponse } from '@models/responses/booking/booking-details-response';
import { VoucherPreviewResponse } from '@models/responses/payment/voucher-preview-response';
import { VoucherResponse } from '@models/responses/payment/voucher-response';
import { BookingService } from '@features/bookings/booking.service';
import { PaymentService, SavedCard } from '@features/payments/payment.service';
import { extractErrorMessage } from '@shared/util/error-message.util';

type PaymentStepState = 'confirm' | 'card' | 'polling';

const POLL_INTERVAL_MS = 2000;
const POLL_TIMEOUT_MS = 30000;

@Component({
    selector: 'app-booking-payment-step',
    imports: [ButtonModule, InputTextModule, FormsModule],
    templateUrl: './booking-payment-step.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './booking-payment-step.component.css'
})
export class BookingPaymentStepComponent implements OnInit, OnChanges, OnDestroy {
  @Input({ required: true }) studio!: Studio;
  /** The chosen range, or null while none is chosen (the button waits for it). */
  @Input() times: { startTime: Date; endTime: Date } | null = null;
  @Input({ required: true }) userId!: number;
  @Input() booking: BookingDetailsResponse | null = null;
  @Input() creating = false;

  @Output() confirmClicked = new EventEmitter<string | undefined>();
  @Output() paymentConfirmed = new EventEmitter<number>();
  @Output() paymentFailed = new EventEmitter<string>();
  @Output() cancelled = new EventEmitter<void>();
  /** "Weiter" was pressed without a day and times. */
  @Output() timesMissing = new EventEmitter<void>();

  state: PaymentStepState = 'confirm';
  pollError: string | null = null;
  /** The unpaid booking was already cancelled (Abbrechen). */
  private withdrawn = false;
  cancelling = false;

  /** Saved at Stripe: paid with one click, without leaving the page. */
  savedCards: SavedCard[] = [];
  loadingCards = false;
  /** On the way to Stripe's page, or charging a saved card. */
  paying = false;
  payError: string | null = null;

  voucherCode = '';
  voucherPreview: VoucherPreviewResponse | null = null;
  voucherError: string | null = null;
  validatingVoucher = false;
  availableVouchers: VoucherResponse[] = [];

  /** How long an unpaid booking holds its time (booking-service rule), for the note in the card step. */
  readonly holdMinutes = inject(RulesService).booking?.paymentHoldMinutes ?? null;

  constructor(private bookingService: BookingService, private paymentService: PaymentService) {}

  ngOnInit(): void {
    this.paymentService.getMyAvailableVouchers(this.userId).subscribe({
      next: vouchers => this.availableVouchers = vouchers,
      // A vouchers-lookup failure shouldn't block the booking flow - the manual code input still works.
      error: () => this.availableVouchers = []
    });
  }

  ngOnChanges(changes: SimpleChanges): void {
    if (changes['booking']) {
      if (this.booking?.clientSecret) {
        this.state = 'card';
        this.preparePayment();
      } else if (!this.booking && this.state === 'card') {
        this.state = 'confirm';
      }
    }
    // Other times, other price: a voucher is checked again for them.
    if (changes['times'] && !changes['times'].firstChange && this.voucherPreview) {
      if (this.times) {
        this.applyVoucher();
      } else {
        this.voucherPreview = null;
      }
    }
  }

  /** amountDueCents===0 with a clientSecret still present means this is a card-verification-only
   * SetupIntent (requiresCardVerification voucher), not a real charge. */
  get isSetupVerification(): boolean {
    return this.booking?.amountDueCents === 0;
  }

  get durationHours(): number {
    return this.times ? (this.times.endTime.getTime() - this.times.startTime.getTime()) / 3_600_000 : 0;
  }

  /** "3 Std." next to the price. */
  get durationLabel(): string {
    return formatDuration(Math.round(this.durationHours * 60));
  }

  get baseAmountCents(): number {
    return Math.round((this.studio.hourlyRateCents ?? 0) * this.durationHours);
  }

  get amountCents(): number {
    return this.voucherPreview?.finalAmountCents ?? this.baseAmountCents;
  }

  formatAmount(cents: number): string {
    return formatEuro(cents);
  }

  applyVoucher(): void {
    const code = this.voucherCode.trim();
    if (!code || this.validatingVoucher || !this.times) return;

    this.validatingVoucher = true;
    this.voucherError = null;

    this.paymentService.validateVoucher(code, this.userId, this.studio.hourlyRateCents, this.durationHours)
      .pipe(finalize(() => this.validatingVoucher = false))
      .subscribe({
        next: preview => this.voucherPreview = preview,
        error: err => {
          this.voucherPreview = null;
          this.voucherError = extractErrorMessage(err, $localize`Gutschein konnte nicht angewendet werden.`);
        }
      });
  }

  removeVoucher(): void {
    this.voucherCode = '';
    this.voucherPreview = null;
    this.voucherError = null;
  }

  applyVoucherChip(voucher: VoucherResponse): void {
    this.voucherCode = voucher.code;
    this.applyVoucher();
  }

  confirmBooking(): void {
    if (!this.times) {
      this.timesMissing.emit();
      return;
    }
    this.confirmClicked.emit(this.voucherPreview ? this.voucherCode.trim() : undefined);
  }

  /**
   * Once createPendingBooking() has run, a real PENDING booking row (blocking the time slot)
   * already exists server-side - abandoning the payment step client-side without cancelling it
   * would leave that slot stuck blocked until the maintenance job eventually expires it. Storno
   * frees it immediately; before a booking exists there's nothing to cancel server-side.
   */
  cancel(): void {
    if (!this.booking) {
      this.cancelled.emit();
      return;
    }

    this.cancelling = true;
    this.withdrawn = true;
    this.bookingService.storno(this.booking.id)
      .pipe(finalize(() => this.cancelling = false))
      .subscribe({
        next: () => this.cancelled.emit(),
        error: () => this.cancelled.emit()
      });
  }

  /**
   * A booking only counts once paid: leaving the page with an unpaid one withdraws it, so it
   * neither holds the time nor lingers as "Ausstehend". Not once the card went through (state
   * 'polling'): that booking is being confirmed.
   */
  ngOnDestroy(): void {
    if (this.booking && this.state !== 'polling' && !this.withdrawn) {
      this.bookingService.storno(this.booking.id).subscribe({ error: () => {} });
    }
  }

  /** Without a saved card (and for the card check) it goes straight to Stripe's page. */
  private preparePayment(): void {
    this.savedCards = [];
    this.payError = null;
    this.paying = false;
    if (this.isSetupVerification) {
      this.openStripePage();
      return;
    }
    this.loadingCards = true;
    this.paymentService.getSavedCards().pipe(catchError(() => of([] as SavedCard[]))).subscribe(cards => {
      this.loadingCards = false;
      this.savedCards = cards;
      if (!cards.length) this.openStripePage();
    });
  }

  openStripePage(): void {
    if (!this.booking) return;
    this.paying = true;
    this.payError = null;
    this.paymentService.checkoutUrl(this.booking.id).subscribe({
      next: url => this.leaveTo(url),
      error: err => {
        this.paying = false;
        this.payError = extractErrorMessage(err, $localize`Die Bezahlseite konnte nicht geöffnet werden.`);
        this.paymentFailed.emit(this.payError);
      }
    });
  }

  /** The bank's 3-D Secure check, if it wants one, opens on top of the page (Stripe's own frame). */
  async payWithSavedCard(card: SavedCard): Promise<void> {
    if (!this.booking?.clientSecret || this.paying) return;
    this.paying = true;
    this.payError = null;
    try {
      // No payment left to put the card on (the visit to Stripe's page replaced it): that page again.
      const session = await firstValueFrom(this.paymentService.prepareSavedCard(this.booking.id));
      const stripe = session.customerId ? await loadStripe(environment.stripePublishableKey) : null;
      if (!stripe) {
        this.openStripePage();
        return;
      }
      const result = await stripe.confirmCardPayment(this.booking.clientSecret, { payment_method: card.id });
      const status = result.paymentIntent?.status;
      if (status === 'succeeded' || status === 'processing') {
        this.onPaid();
        return;
      }
      this.payError = result.error?.message ?? $localize`Zahlung konnte nicht bestätigt werden.`;
    } catch {
      this.payError = $localize`Zahlung fehlgeschlagen.`;
    }
    this.paying = false;
    this.paymentFailed.emit(this.payError!);
  }

  cardLabel(card: SavedCard): string {
    return `${card.brand.charAt(0).toUpperCase()}${card.brand.slice(1)} •••• ${card.last4}`;
  }

  /** A full page change: the pending booking stays and is confirmed (or withdrawn) on the way back. */
  protected leaveTo(url: string): void {
    window.location.assign(url);
  }

  onPaid(): void {
    this.state = 'polling';
    this.pollError = null;
    this.pollBookingStatus(Date.now());
  }

  private pollBookingStatus(startedAt: number): void {
    if (!this.booking) return;
    const id = this.booking.id;

    // First let payment-service check at Stripe (a lost webhook can't hold the booking up), then read it.
    this.paymentService.syncWithStripe(id).pipe(
      catchError(() => of(undefined)),
      switchMap(() => this.bookingService.getBookingById(id))
    ).subscribe({
      next: details => {
        if (details.status === 'CONFIRMED') {
          this.paymentConfirmed.emit(this.booking!.id);
          return;
        }

        // FAILED: the hold ran out (or the card check was refused); CANCELLED: left meanwhile.
        if (details.status === 'FAILED' || details.status === 'CANCELLED') {
          this.pollError = $localize`Die Zahlung konnte nicht bestätigt werden.`;
          this.paymentFailed.emit(this.pollError);
          return;
        }

        this.scheduleNextPoll(startedAt);
      },
      error: () => this.scheduleNextPoll(startedAt)
    });
  }

  private scheduleNextPoll(startedAt: number): void {
    if (Date.now() - startedAt >= POLL_TIMEOUT_MS) {
      this.pollError = $localize`Die Bestätigung dauert länger als erwartet. Bitte prüfe deine Buchungen in Kürze erneut.`;
      this.paymentFailed.emit(this.pollError);
      return;
    }

    setTimeout(() => this.pollBookingStatus(startedAt), POLL_INTERVAL_MS);
  }
}

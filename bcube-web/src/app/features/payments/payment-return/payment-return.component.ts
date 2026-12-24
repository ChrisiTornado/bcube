import { ChangeDetectionStrategy, ChangeDetectorRef, Component, OnDestroy, OnInit } from '@angular/core';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { catchError, of, Subscription, switchMap, take, throwError, timer } from 'rxjs';
import { BookingService } from '@features/bookings/booking.service';
import { PaymentService } from '@features/payments/payment.service';
import { extractErrorMessage } from '@shared/util/error-message.util';

const POLL_INTERVAL_MS = 2000;
const POLL_ATTEMPTS = 15;

/**
 * Where Stripe's payment page sends the customer back to: confirms the booking after a payment (or
 * card check), withdraws it after "back". The address decides nothing by itself: the server asks
 * Stripe whether it was paid, and only a still unpaid booking is withdrawn.
 */
@Component({
  selector: 'app-payment-return',
  imports: [ButtonModule, RouterLink],
  template: `
    <div class="payment-return">
      @if (error) {
        <p>{{ error }}</p>
        <a pButton routerLink="/bookings" i18n>Zu meinen Buchungen</a>
      } @else {
        <i class="pi pi-spin pi-spinner"></i>
        <p i18n>Zahlung wird bestätigt…</p>
      }
    </div>
  `,
  styles: '.payment-return { display: flex; flex-direction: column; align-items: center; gap: 1rem; padding: 4rem 1rem; text-align: center; }',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class PaymentReturnComponent implements OnInit, OnDestroy {
  error: string | null = null;
  private subscription?: Subscription;

  constructor(
    private route: ActivatedRoute,
    private router: Router,
    private bookingService: BookingService,
    private paymentService: PaymentService,
    private messageService: MessageService,
    private changes: ChangeDetectorRef
  ) {}

  ngOnInit(): void {
    const query = this.route.snapshot.queryParamMap;
    const id = Number(query.get('booking'));
    if (!id) {
      this.router.navigate(['/bookings']);
      return;
    }
    if (query.get('result') === 'success') {
      this.confirm(id);
    } else {
      this.withdraw(id);
    }
  }

  ngOnDestroy(): void {
    this.subscription?.unsubscribe();
  }

  private confirm(id: number): void {
    // A free booking still needs its card check verified; a paid one only the look at Stripe.
    this.subscription = this.paymentService.getByBooking(id).pipe(
      switchMap(payment => payment.status === 'REQUIRES_CARD_VERIFICATION'
        ? this.paymentService.confirmCardVerification(id)
        : of(undefined)),
      catchError(err => throwError(() => extractErrorMessage(err, $localize`Die Zahlung konnte nicht bestätigt werden.`))),
      switchMap(() => timer(0, POLL_INTERVAL_MS).pipe(
        take(POLL_ATTEMPTS),
        switchMap(() => this.paymentService.syncWithStripe(id).pipe(
          catchError(() => of(undefined)),
          switchMap(() => this.bookingService.getBookingById(id)),
          catchError(() => of(null))
        ))
      ))
    ).subscribe({
      next: booking => {
        if (booking?.status === 'CONFIRMED') {
          this.subscription?.unsubscribe();
          this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`,
            detail: $localize`Buchung erfolgreich bestätigt` });
          this.router.navigate(['/booking-details', id], { replaceUrl: true });
        } else if (booking?.status === 'FAILED' || booking?.status === 'CANCELLED') {
          this.subscription?.unsubscribe();
          this.fail($localize`Die Zahlung konnte nicht bestätigt werden.`);
        }
      },
      error: (message: string) => this.fail(message),
      complete: () => this.fail($localize`Die Bestätigung dauert länger als erwartet. Bitte prüfe deine Buchungen in Kürze erneut.`)
    });
  }

  private withdraw(id: number): void {
    this.subscription = this.bookingService.getBookingById(id).subscribe({
      next: booking => {
        // Only an unpaid booking: a link to this address must never cancel a confirmed one.
        if (booking.status !== 'PENDING') {
          this.router.navigate(['/booking-details', id], { replaceUrl: true });
          return;
        }
        const back = () => {
          this.messageService.add({ key: 'main', severity: 'info', summary: $localize`Zahlung abgebrochen`,
            detail: $localize`Es wurde nichts abgebucht.` });
          this.router.navigate(booking.studio ? ['/studio-details', booking.studio.id] : ['/studios'], { replaceUrl: true });
        };
        this.bookingService.storno(id).subscribe({ next: back, error: back });
      },
      error: () => this.router.navigate(['/bookings'], { replaceUrl: true })
    });
  }

  private fail(message: string): void {
    this.error = message;
    this.changes.markForCheck();
  }
}

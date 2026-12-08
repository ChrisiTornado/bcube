import { ChangeDetectionStrategy, Component, EventEmitter, Input, Output } from '@angular/core';
import { CurrencyPipe } from '@angular/common';
import { HttpErrorResponse } from '@angular/common/http';
import { ButtonModule } from 'primeng/button';
import { DialogModule } from 'primeng/dialog';
import { MessageService } from 'primeng/api';
import { finalize } from 'rxjs';
import { PaymentService } from '@features/payments/payment.service';
import { PaymentResponse } from '@models/responses/payment/payment-response';
import { extractErrorMessage } from '@shared/util/error-message.util';

/** What is left to refund of [payment] (0 unless it was paid). */
export function refundableCents(payment: PaymentResponse): number {
  if (payment.status !== 'SUCCEEDED' && payment.status !== 'PARTIALLY_REFUNDED') return 0;
  return Math.max(0, payment.finalAmountCents - (payment.refundedAmountCents ?? 0));
}

/**
 * Admin: refund part of a payment without cancelling the booking (goodwill, a fault in the cube),
 * like the app's booking details. Refunds add up; payment-service caps them at what is left.
 */
@Component({
  selector: 'app-refund-payment',
  imports: [ButtonModule, DialogModule, CurrencyPipe],
  templateUrl: './refund-payment.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './refund-payment.component.css'
})
export class RefundPaymentComponent {
  @Input({ required: true }) payment!: PaymentResponse;
  @Output() refunded = new EventEmitter<PaymentResponse>();

  readonly choices = [25, 50, 75, 100];
  percent = 100;
  visible = false;
  loading = false;

  constructor(private paymentService: PaymentService, private messageService: MessageService) { }

  get refundable(): number {
    return refundableCents(this.payment);
  }

  /** In euros, for the currency pipe. */
  amountFor(percent: number): number {
    return Math.min(Math.round(this.payment.finalAmountCents * percent / 100), this.refundable) / 100;
  }

  open(): void {
    this.percent = 100;
    this.visible = true;
  }

  refund(): void {
    this.loading = true;
    this.paymentService.refund(this.payment.bookingId, this.percent)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: payment => {
          this.visible = false;
          this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`, detail: $localize`Erstattung veranlasst.` });
          this.refunded.emit(payment);
        },
        error: (err: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: $localize`Fehler`,
            detail: extractErrorMessage(err, $localize`Erstattung fehlgeschlagen.`)
          });
        }
      });
  }
}

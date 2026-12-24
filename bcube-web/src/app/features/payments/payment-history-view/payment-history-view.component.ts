import { formatEuro } from '@shared/util/money.util';
import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ActivatedRoute, Router } from '@angular/router';
import { TableModule } from 'primeng/table';
import { ButtonModule } from 'primeng/button';
import { MessageService } from 'primeng/api';
import { HttpErrorResponse } from '@angular/common/http';
import { finalize } from 'rxjs';

import { AuthService } from '@core/services/auth.service';
import { PaymentService } from '@features/payments/payment.service';
import { CreditNote, PaymentResponse } from '@models/responses/payment/payment-response';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { getPaymentStatusLabel } from '@shared/util/payment-status.util';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { extractErrorMessage } from '@shared/util/error-message.util';

import { PagerComponent } from '@shared/ui/pager/pager.component';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
@Component({
    selector: 'app-payment-history-view',
    imports: [BackButtonComponent, PagerComponent, CommonModule, TableModule, ButtonModule, LoadingSpinnerComponent],
    templateUrl: './payment-history-view.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './payment-history-view.component.css'
})
export class PaymentHistoryViewComponent implements OnInit {
  readonly size = 10;

  payments: PaymentResponse[] = [];
  loading = false;
  page = 0;
  totalPages = 0;
  downloadingInvoiceId: number | null = null;
  downloadingCreditNoteId: number | null = null;

  /** Set when an admin looks at a customer's payments (users/:userId/payments); else the own. */
  customerId: number | null = null;
  /** The customer's name, handed over by the users list (the route only has the id). */
  customerName: string | null = null;

  constructor(
    private paymentService: PaymentService,
    private authService: AuthService,
    private messageService: MessageService,
    private router: Router,
    private route: ActivatedRoute
  ) {}

  ngOnInit(): void {
    const param = this.route.snapshot.paramMap.get('userId');
    this.customerId = param ? Number(param) : null;
    this.customerName = history.state?.userName ?? null;
    this.loadPage(0);
  }

  get title(): string {
    if (this.customerId === null) return $localize`Zahlungsverlauf`;
    return this.customerName ? $localize`Zahlungen von ${this.customerName}:customerName:` : $localize`Zahlungen von Kunde #${this.customerId}:customerId:`;
  }

  goBack(): void {
    if (this.customerId !== null) {
      this.router.navigate([getDashboardPath(true, 'users'), this.customerId]);
    } else {
      this.router.navigate([getDashboardPath(this.authService.isAdmin(), 'profile')]);
    }
  }

  loadPage(page: number): void {
    const userId = this.customerId ?? this.authService.getUser()?.id;
    if (!userId) return;

    this.loading = true;
    this.paymentService.getHistory(userId, page, this.size)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: res => {
          this.payments = res.content;
          this.totalPages = res.totalPages;
          this.page = page;
        },
        error: (err: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: $localize`Fehler`,
            detail: extractErrorMessage(err, $localize`Zahlungen konnten nicht geladen werden.`)
          });
        }
      });
  }

  getStatusLabel(status: string): string {
    return getPaymentStatusLabel(status);
  }

  formatAmount(cents: number): string {
    return formatEuro(cents);
  }

  /** The credit note of a refund (corrects the invoice). */
  downloadCreditNote(payment: PaymentResponse, note: CreditNote): void {
    if (this.downloadingCreditNoteId) return;

    this.downloadingCreditNoteId = note.id;
    this.paymentService.downloadCreditNote(payment.id, note.id)
      .pipe(finalize(() => this.downloadingCreditNoteId = null))
      .subscribe({
        next: blob => {
          const url = URL.createObjectURL(blob);
          const link = document.createElement('a');
          link.href = url;
          link.download = `${note.number}.pdf`;
          link.click();
          URL.revokeObjectURL(url);
        },
        error: (err: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: $localize`Fehler`,
            detail: extractErrorMessage(err, $localize`Gutschrift konnte nicht heruntergeladen werden.`)
          });
        }
      });
  }

  downloadInvoice(payment: PaymentResponse): void {
    if (!payment.invoiceNumber || this.downloadingInvoiceId) return;

    this.downloadingInvoiceId = payment.id;
    this.paymentService.downloadInvoice(payment.id)
      .pipe(finalize(() => this.downloadingInvoiceId = null))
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
}

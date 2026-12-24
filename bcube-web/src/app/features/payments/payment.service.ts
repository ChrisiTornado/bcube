import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map } from 'rxjs';
import { environment } from '@environments/environment';
import { currentLanguage } from '@core/i18n/language';
import { ApiResponse } from '@models/responses/api-response';
import { PageResponse } from '@models/responses/page-response';
import { PaymentResponse } from '@models/responses/payment/payment-response';
import { VoucherPreviewResponse } from '@models/responses/payment/voucher-preview-response';
import { VoucherResponse } from '@models/responses/payment/voucher-response';

@Injectable({
  providedIn: 'root'
})
export class PaymentService {
  constructor(private http: HttpClient) {}

  getHistory(userId: number, page: number, size: number): Observable<PageResponse<PaymentResponse>> {
    return this.http
      .get<ApiResponse<PageResponse<PaymentResponse>>>(`${environment.paymentApiUrl}/user/${userId}`, { params: { page, size } })
      .pipe(map(res => res.data));
  }

  getByBooking(bookingId: number): Observable<PaymentResponse> {
    return this.http
      .get<ApiResponse<PaymentResponse>>(`${environment.paymentApiUrl}/booking/${bookingId}`)
      .pipe(map(res => res.data));
  }

  validateVoucher(code: string, userId: number, hourlyRateCents: number, durationHours: number): Observable<VoucherPreviewResponse> {
    return this.http
      .post<ApiResponse<VoucherPreviewResponse>>(`${environment.paymentApiUrl}/vouchers/validate`, {
        code, userId, hourlyRateCents, durationHours
      })
      .pipe(map(res => res.data));
  }

  getMyAvailableVouchers(userId: number): Observable<VoucherResponse[]> {
    return this.http
      .get<ApiResponse<VoucherResponse[]>>(`${environment.paymentApiUrl}/vouchers/my-available`, { params: { userId } })
      .pipe(map(res => res.data));
  }

  /** Asks payment-service to check the payment at Stripe and confirm the booking (no webhook needed). */
  syncWithStripe(bookingId: number): Observable<void> {
    return this.http
      .post<ApiResponse<void>>(`${environment.paymentApiUrl}/${bookingId}/sync`, {})
      .pipe(map(() => undefined));
  }

  confirmCardVerification(bookingId: number): Observable<void> {
    return this.http
      .post<ApiResponse<void>>(`${environment.paymentApiUrl}/${bookingId}/confirm-card-verification`, {})
      .pipe(map(() => undefined));
  }

  /** Admin: refunds [percent] of what was paid. Refunds add up; payment-service caps them at
   *  what is left, and the booking stays as it is. */
  refund(bookingId: number, percent: number): Observable<PaymentResponse> {
    return this.http
      .post<ApiResponse<PaymentResponse>>(`${environment.paymentApiUrl}/${bookingId}/refund`, { refundPercentage: percent })
      .pipe(map(res => res.data));
  }

  downloadCreditNote(paymentId: number, creditNoteId: number): Observable<Blob> {
    return this.http.get(`${environment.paymentApiUrl}/${paymentId}/credit-notes/${creditNoteId}`, { responseType: 'blob' });
  }

  downloadInvoice(paymentId: number): Observable<Blob> {
    return this.http.get(`${environment.paymentApiUrl}/${paymentId}/invoice`, { responseType: 'blob' });
  }

  /** Puts the user's Stripe customer on the booking's payment, so a saved card can pay it. */
  prepareSavedCard(bookingId: number): Observable<{ customerId: string | null }> {
    return this.http.post<ApiResponse<{ customerId: string | null }>>(`${environment.paymentApiUrl}/${bookingId}/wallet-session`, null,
      { params: { platform: 'web' } }).pipe(map(res => res.data));
  }

  /** Stripe's hosted payment page (or card check) for the booking; the browser goes there. */
  checkoutUrl(bookingId: number): Observable<string> {
    return this.http.post<ApiResponse<{ url: string }>>(`${environment.paymentApiUrl}/${bookingId}/checkout-session`, null,
      { params: { lang: currentLanguage() } }).pipe(map(res => res.data.url));
  }

  /** The signed-in user's saved cards (stored at Stripe). */
  getSavedCards(): Observable<SavedCard[]> {
    return this.http.get<ApiResponse<SavedCard[]>>(`${environment.paymentApiUrl}/methods`).pipe(map(res => res.data ?? []));
  }

  removeSavedCard(paymentMethodId: string): Observable<void> {
    return this.http.delete<ApiResponse<void>>(`${environment.paymentApiUrl}/methods/${encodeURIComponent(paymentMethodId)}`)
      .pipe(map(() => undefined));
  }

  /** Downloads the invoice and saves it under its number. */
  saveInvoice(payment: { id: number; invoiceNumber?: string | null }): Observable<void> {
    return this.downloadInvoice(payment.id).pipe(map(blob => {
      const url = URL.createObjectURL(blob);
      const link = document.createElement('a');
      link.href = url;
      link.download = `${payment.invoiceNumber}.pdf`;
      link.click();
      URL.revokeObjectURL(url);
    }));
  }
}

/** A card saved at Stripe; `wallet` is e.g. apple_pay / google_pay when it came from there. */
export interface SavedCard {
  id: string;
  brand: string;
  last4: string;
  expMonth: number;
  expYear: number;
  wallet: string | null;
}

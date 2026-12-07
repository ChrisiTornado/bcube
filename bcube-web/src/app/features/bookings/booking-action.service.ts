import { Injectable } from '@angular/core';
import { HttpErrorResponse } from '@angular/common/http';
import { BookingService } from '@features/bookings/booking.service';
import { BookingResponse } from '@models/responses/booking/booking-response';
import { ApiResponse } from '@models/responses/api-response';
import { finalize } from 'rxjs';
import { ConfirmationService, MessageService } from 'primeng/api';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { RulesService } from '@core/services/rules.service';
import { AuthService } from '@core/services/auth.service';

/** Shared confirm-then-cancel-booking flow, reused by both the admin and user booking views. */
@Injectable({
  providedIn: 'root'
})
export class BookingActionService {
  constructor(
    private confirmationService: ConfirmationService,
    private messageService: MessageService,
    private bookingService: BookingService,
    private rulesService: RulesService,
    private authService: AuthService) { }

  confirmStorno(
    booking: BookingResponse,
    onSuccess?: () => void,
    onError?: () => void,
    setLoading?: (loading: boolean) => void
  ): void {
    // The refund share follows booking-service's rule (GET /api/bookings/rules); an admin
    // cancelling someone else's booking refunds it in full.
    const user = this.authService.getUser();
    const byAdmin = this.authService.isAdmin(user) && booking.user?.id !== user?.id;
    const refund = byAdmin ? 100 : this.rulesService.refundPercent(new Date(booking.startTime));
    const refundNote = refund === null ? '' : ` Eine bezahlte Buchung wird zu ${refund} % erstattet.`;
    this.confirmationService.confirm({
      message: `Möchten Sie die Buchung "${booking.id}" für den Cube "${booking.studio?.name ?? 'gelöschter Cube'}" wirklich stornieren?${refundNote}`,
      header: 'Stornieren bestätigen',
      icon: 'pi pi-exclamation-triangle',
      acceptLabel: 'Ja',
      rejectLabel: 'Abbrechen',
      accept: () => this.executeStorno(booking, onSuccess, onError, setLoading)
    });
  }

  private executeStorno(
    booking: BookingResponse,
    onSuccess?: () => void,
    onError?: () => void,
    setLoading?: (loading: boolean) => void
  ): void {
    if (setLoading) setLoading(true);

    this.bookingService.storno(booking.id)
      .pipe(finalize(() => setLoading?.(false)))
      .subscribe({
        next: (res: ApiResponse<number>) => {
          this.messageService.add({
            key: 'main',
            severity: 'success',
            summary: 'Erfolg',
            detail: res.message
          });
          this.bookingService.reloadBookings();
          onSuccess?.();
        },
        error: (err: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: 'Fehler',
            detail: extractErrorMessage(err, 'Stornierung fehlgeschlagen.')
          });
          onError?.();
        }
      });
  }
}

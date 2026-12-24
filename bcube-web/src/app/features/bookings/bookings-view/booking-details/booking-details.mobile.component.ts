import { RouterLink } from '@angular/router';
import { ChangeDetectionStrategy, Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { RefundPaymentComponent } from '@features/payments/refund-payment/refund-payment.component';
import { ConditionReportDialogComponent } from '@features/bookings/condition-report/condition-report-dialog.component';
import { BookingDetailsComponent } from './booking-details.component';

/**
 * One booking on a phone. Standing at the door is the main use, so the access block (code,
 * check-in and check-out) comes before the booking data, and cancel / refund stay pinned to the
 * bottom edge. Loading, check-in and out, invoice and cancelling are the desktop view's, as are
 * the card styles.
 */
@Component({
  selector: 'app-booking-details-mobile',
  imports: [
    BackButtonComponent,
    CommonModule,
    FormsModule,
    ButtonModule,
    RouterLink,
    LoadingSpinnerComponent,
    RefundPaymentComponent,
    ConditionReportDialogComponent
  ],
  templateUrl: './booking-details.component.html',
  styleUrls: ['./booking-details.component.css', './booking-details.mobile.component.css'],
  changeDetection: ChangeDetectionStrategy.Eager
})
export class BookingDetailsMobileComponent extends BookingDetailsComponent {
  override readonly phone: boolean = true;
}

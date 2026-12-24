import { ChangeDetectionStrategy, Component, Input, ViewChild } from '@angular/core';
import { ButtonModule } from 'primeng/button';
import { BookingPaymentStepComponent } from '@features/payments/booking-payment-step/booking-payment-step.component';
import { BookingTimePickerComponent } from '../booking-time-picker/booking-time-picker.component';
import type { StudioDetailsComponent } from '../studio-details.component';

/** Booking a cube: times and payment for customers, sign-in for guests. State and steps are the page's. */
@Component({
  selector: 'app-studio-booking-panel',
  imports: [ButtonModule, BookingTimePickerComponent, BookingPaymentStepComponent],
  templateUrl: './studio-booking-panel.component.html',
  styleUrl: './studio-booking-panel.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class StudioBookingPanelComponent {
  @Input({ required: true }) page!: StudioDetailsComponent;
  @ViewChild(BookingTimePickerComponent) picker?: BookingTimePickerComponent;
}

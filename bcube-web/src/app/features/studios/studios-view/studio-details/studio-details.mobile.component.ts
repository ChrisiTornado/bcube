import { ChangeDetectionStrategy, Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ButtonModule } from 'primeng/button';
import { FullCalendarModule } from '@fullcalendar/angular';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { MarkdownPipe } from '@shared/util/markdown.pipe';
import { UpdateStudioComponent } from '@features/studios/studios-view/update-studio/update-studio.component';
import { BookingPaymentStepComponent } from '@features/payments/booking-payment-step/booking-payment-step.component';
import { studioGalleryImages } from './studio-gallery/studio-gallery.component';
import { SwipeGalleryComponent } from '@shared/ui/swipe-gallery/swipe-gallery.component';
import { BookingTimePickerComponent } from './booking-time-picker/booking-time-picker.component';
import { StudioDetailsComponent } from './studio-details.component';

/**
 * One cube on a phone: photos, price and facts first, the booking (calendar, times, payment) as
 * one block below, and "Jetzt buchen" pinned to the bottom edge to jump there. Loading,
 * calendar, booking flow and payment are the desktop view's, as are the card styles; the phone
 * stylesheet only rearranges them.
 */
@Component({
  selector: 'app-studio-details-mobile',
  imports: [
    BackButtonComponent,
    CommonModule,
    ButtonModule,
    LoadingSpinnerComponent,
    FullCalendarModule,
    UpdateStudioComponent,
    MarkdownPipe,
    SwipeGalleryComponent,
    BookingTimePickerComponent,
    BookingPaymentStepComponent
  ],
  templateUrl: './studio-details.mobile.component.html',
  styleUrls: ['./studio-details.component.css', './studio-details.mobile.component.css'],
  changeDetection: ChangeDetectionStrategy.Eager
})
export class StudioDetailsMobileComponent extends StudioDetailsComponent {
  get photos(): string[] {
    return studioGalleryImages(this.studio);
  }
}

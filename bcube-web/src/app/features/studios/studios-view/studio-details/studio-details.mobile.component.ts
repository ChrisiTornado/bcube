import { ChangeDetectionStrategy, Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { MarkdownPipe } from '@shared/util/markdown.pipe';
import { UpdateStudioComponent } from '@features/studios/studios-view/update-studio/update-studio.component';
import { studioGalleryImages } from './studio-gallery/studio-gallery.component';
import { SwipeGalleryComponent } from '@shared/ui/swipe-gallery/swipe-gallery.component';
import { StudioDetailsComponent } from './studio-details.component';
import { StudioDayComponent } from './studio-day/studio-day.component';
import { StudioBookingPanelComponent } from './studio-booking-panel/studio-booking-panel.component';

/**
 * One cube on a phone: photos, price and facts first, the booking (calendar, times, payment) as
 * one block below. Loading,
 * calendar, booking flow and payment are the desktop view's, as are the card styles; the phone
 * stylesheet only rearranges them.
 */
@Component({
  selector: 'app-studio-details-mobile',
  imports: [StudioDayComponent, StudioBookingPanelComponent, 
    BackButtonComponent,
    CommonModule,
    ButtonModule,
    LoadingSpinnerComponent,
    UpdateStudioComponent,
    MarkdownPipe,
    SwipeGalleryComponent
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

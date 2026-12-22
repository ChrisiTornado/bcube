import { ChangeDetectionStrategy, Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { SelectModule } from 'primeng/select';
import { TableModule } from 'primeng/table';
import { StornoBookingComponent } from '@features/bookings/bookings-view/storno-booking/storno-booking.component';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { BookingsViewComponent } from './bookings-view.component';

/**
 * The bookings on a phone: one card per booking instead of a table, filters folded away until
 * needed. Loading, filtering, sorting, paging and cancelling are the desktop view's.
 */
@Component({
  selector: 'app-bookings-view-mobile',
  imports: [
    PagerComponent,
    CommonModule,
    TableModule,
    ButtonModule,
    SelectModule,
    LoadingSpinnerComponent,
    StornoBookingComponent,
    FormsModule
  ],
  templateUrl: './bookings-view.mobile.component.html',
  styleUrl: './bookings-view.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class BookingsViewMobileComponent extends BookingsViewComponent {
  get filtersActive(): boolean {
    return !!this.userFilter || !!this.studioFilter;
  }

  resetFilters(): void {
    this.userFilter = null;
    this.studioFilter = null;
    this.updateFilters();
  }

  goToPage(page: number): void {
    if (this.isAdmin) {
      this.loadAdminPage(page);
    } else {
      this.loadUserPage(this.authService.getUser()!.id, page);
    }
  }
}

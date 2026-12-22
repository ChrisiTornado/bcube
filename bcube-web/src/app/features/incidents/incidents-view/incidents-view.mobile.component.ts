import { ChangeDetectionStrategy, Component } from '@angular/core';
import { DatePipe } from '@angular/common';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';
import { IncidentsViewComponent } from './incidents-view.component';

/**
 * Reported problems on a phone: filter chips scroll sideways, cards are full width. Loading, filtering and paging are the desktop view's; the template is shared.
 */
@Component({
  selector: 'app-incidents-view-mobile',
  imports: [ButtonModule, DatePipe, RouterLink, LoadingSpinnerComponent, PagerComponent],
  templateUrl: './incidents-view.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrls: ['./incidents-view.component.css', './incidents-view.mobile.component.css']
})
export class IncidentsViewMobileComponent extends IncidentsViewComponent {}

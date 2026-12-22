import { ChangeDetectionStrategy, Component } from '@angular/core';
import { CommonModule } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { ButtonModule } from 'primeng/button';
import { FullCalendarModule } from '@fullcalendar/angular';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { CalendarViewComponent } from './calendar-view.component';

/**
 * The booking calendar on a phone: the month on top (a dot marks a day with sessions), the sessions
 * of the chosen day as cards below it. Loading, the calendar and the day selection are the desktop view's, as are the
 * session card styles.
 */
@Component({
  selector: 'app-calendar-view-mobile',
  imports: [CommonModule, FormsModule, ButtonModule, FullCalendarModule, LoadingSpinnerComponent],
  templateUrl: './calendar-view.mobile.component.html',
  styleUrls: ['./calendar-view.component.css', './calendar-view.mobile.component.css'],
  changeDetection: ChangeDetectionStrategy.Eager
})
export class CalendarViewMobileComponent extends CalendarViewComponent {}

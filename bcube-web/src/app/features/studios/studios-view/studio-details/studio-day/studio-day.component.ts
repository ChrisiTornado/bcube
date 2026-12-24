import { ChangeDetectionStrategy, Component, Input } from '@angular/core';
import { FullCalendarModule } from '@fullcalendar/angular';
import { CalendarOptions } from 'fullcalendar';

/** A cube's availability calendar with the chosen day and what is taken on it. */
@Component({
  selector: 'app-studio-day',
  imports: [FullCalendarModule],
  templateUrl: './studio-day.component.html',
  styleUrl: './studio-day.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class StudioDayComponent {
  @Input({ required: true }) options!: CalendarOptions;
  @Input() date: Date | null = null;
  @Input() dateLabel = '';
  @Input() times: string[] = [];
}

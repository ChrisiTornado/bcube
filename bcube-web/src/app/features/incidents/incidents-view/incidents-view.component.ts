import { ChangeDetectionStrategy, Component, OnInit } from '@angular/core';
import { DatePipe } from '@angular/common';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { finalize } from 'rxjs';
import { IncidentService } from '@features/incidents/incident.service';
import { INCIDENT_STATUS_LABELS, IncidentResponse, IncidentStatus } from '@models/responses/incident/incident-response';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { PagerComponent } from '@shared/ui/pager/pager.component';

/** Admin: problems customers reported at check-in or check-out (same as the app's Meldungen). */
@Component({
  selector: 'app-incidents-view',
  imports: [ButtonModule, DatePipe, RouterLink, LoadingSpinnerComponent, PagerComponent],
  templateUrl: './incidents-view.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './incidents-view.component.css'
})
export class IncidentsViewComponent implements OnInit {
  readonly labels = INCIDENT_STATUS_LABELS;
  readonly filters: { value: IncidentStatus | null; label: string }[] = [
    { value: 'OPEN', label: $localize`Offen` },
    { value: 'IN_PROGRESS', label: $localize`In Bearbeitung` },
    { value: 'RESOLVED', label: $localize`Erledigt` },
    { value: null, label: $localize`Alle` }
  ];

  incidents: IncidentResponse[] = [];
  status: IncidentStatus | null = 'OPEN';
  page = 0;
  totalPages = 0;
  loading = false;
  loadError = false;

  constructor(private incidentService: IncidentService) { }

  ngOnInit(): void {
    this.loadPage(0);
  }

  select(status: IncidentStatus | null): void {
    this.status = status;
    this.loadPage(0);
  }

  loadPage(page: number): void {
    this.loading = true;
    this.loadError = false;
    this.incidentService.getPage(page, this.status)
      .pipe(finalize(() => (this.loading = false)))
      .subscribe({
        next: result => {
          this.incidents = result.content;
          this.page = page;
          this.totalPages = result.totalPages;
        },
        error: () => (this.loadError = true)
      });
  }
}

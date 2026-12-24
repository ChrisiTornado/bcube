import { ChangeDetectionStrategy, Component, OnInit } from '@angular/core';
import { DatePipe } from '@angular/common';
import { FormsModule } from '@angular/forms';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, Router, RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { MessageService } from 'primeng/api';
import { finalize } from 'rxjs';
import { IncidentService } from '@features/incidents/incident.service';
import { INCIDENT_STATUS_LABELS, IncidentResponse, IncidentStatus } from '@models/responses/incident/incident-response';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { extractErrorMessage } from '@shared/util/error-message.util';

/**
 * Admin: one incident with its photos, the customer, the booking and the cube's booking just
 * before (who most likely left the problem); status and an internal note. The mail to the
 * admins links here.
 */
@Component({
  selector: 'app-incident-details',
  imports: [ButtonModule, DatePipe, FormsModule, RouterLink, BackButtonComponent, LoadingSpinnerComponent],
  templateUrl: './incident-details.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './incident-details.component.css'
})
export class IncidentDetailsComponent implements OnInit {
  readonly labels = INCIDENT_STATUS_LABELS;
  readonly statuses: IncidentStatus[] = ['OPEN', 'IN_PROGRESS', 'RESOLVED'];

  incident: IncidentResponse | null = null;
  loading = false;
  loadError = false;
  saving = false;
  status: IncidentStatus = 'OPEN';
  note = '';
  overlayImage: string | null = null;
  private id = 0;

  constructor(
    private route: ActivatedRoute,
    private router: Router,
    private incidentService: IncidentService,
    private messageService: MessageService
  ) { }

  ngOnInit(): void {
    this.id = Number(this.route.snapshot.paramMap.get('id'));
    this.load();
  }

  load(): void {
    this.loading = true;
    this.loadError = false;
    this.incidentService.get(this.id)
      .pipe(finalize(() => (this.loading = false)))
      .subscribe({
        next: incident => this.show(incident),
        error: () => (this.loadError = true)
      });
  }

  save(): void {
    if (this.saving) return;
    const note = this.note.trim();
    this.saving = true;
    this.incidentService.update(this.id, this.status, note === '' ? null : note)
      .pipe(finalize(() => (this.saving = false)))
      .subscribe({
        next: res => {
          this.show({ ...res.data, images: this.incident?.images ?? res.data.images, previousBooking: this.incident?.previousBooking ?? res.data.previousBooking });
          this.messageService.add({ key: 'main', severity: 'success', summary: $localize`Erfolg`, detail: $localize`Meldung gespeichert` });
        },
        error: (err: HttpErrorResponse) =>
          this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`, detail: extractErrorMessage(err, $localize`Speichern fehlgeschlagen.`) })
      });
  }

  goBack(): void {
    this.router.navigateByUrl(history.state?.returnUrl ?? '/admin-dashboard/incidents');
  }

  private show(incident: IncidentResponse): void {
    this.incident = incident;
    this.status = incident.status;
    this.note = incident.adminNote ?? '';
  }
}

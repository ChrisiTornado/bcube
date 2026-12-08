import { Component, DestroyRef, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthService } from '@core/services/auth.service';
import { MainNavComponent, NavItem } from '@app/layout/main-nav/main-nav.component';
import { NavigationEnd, Router, RouterModule } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { ConfirmationService } from 'primeng/api';
import { filter } from 'rxjs/operators';
import { IncidentService } from '@features/incidents/incident.service';

@Component({
    selector: 'app-admin-shell',
    imports: [RouterModule, ToastModule, MainNavComponent, ConfirmDialogModule],
    templateUrl: './admin-shell.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './admin-shell.component.css'
})
export class AdminShellComponent implements OnInit {
  items: NavItem[] = this.buildItems(0);

  constructor(
    private router: Router,
    private messageService: MessageService,
    private authService: AuthService,
    private confirmationService: ConfirmationService,
    private incidentService: IncidentService,
    private destroyRef: DestroyRef
  ) {}

  ngOnInit(): void {
    const message = sessionStorage.getItem('loginSuccessMessage');

    if (message) {
      setTimeout(() => {
        this.messageService.add({
          key: 'main',
          severity: 'success',
          summary: $localize`Erfolg`,
          detail: message
        });
      }, 0);
      sessionStorage.removeItem('loginSuccessMessage');
    }

    // Open + in-progress incidents next to "Meldungen", refreshed on every navigation.
    this.loadIncidentCount();
    this.router.events
      .pipe(filter(event => event instanceof NavigationEnd), takeUntilDestroyed(this.destroyRef))
      .subscribe(() => this.loadIncidentCount());
  }

  confirmLogout(): void {
    this.confirmationService.confirm({
      message: $localize`Sind Sie sicher, dass Sie sich abmelden möchten?`,
      header: $localize`Abmeldung bestätigen`,
      icon: 'pi pi-exclamation-triangle',
      acceptLabel: $localize`Ja`,
      rejectLabel: $localize`Abbrechen`,
      accept: () => this.authService.logout()
    });
  }

  private loadIncidentCount(): void {
    this.incidentService.unresolvedCount()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({ next: count => (this.items = this.buildItems(count)), error: () => {} });
  }

  private buildItems(unresolvedIncidents: number): NavItem[] {
    return [
      { label: $localize`Cubes`, icon: 'pi pi-building', path: '/admin-dashboard/studios', match: ['studios', 'studio-details'] },
      { label: $localize`Nutzer`, icon: 'pi pi-users', path: '/admin-dashboard/users', match: ['users'] },
      { label: $localize`Buchungen`, icon: 'pi pi-folder-open', path: '/admin-dashboard/bookings', match: ['bookings', 'booking-details'] },
      { label: $localize`Kalender`, icon: 'pi pi-calendar', path: '/admin-dashboard/calendar', match: ['calendar'] },
      { label: $localize`Gutscheine`, icon: 'pi pi-ticket', path: '/admin-dashboard/vouchers', match: ['vouchers'] },
      {
        label: unresolvedIncidents > 0 ? $localize`Meldungen (${unresolvedIncidents}:count:)` : $localize`Meldungen`,
        icon: 'pi pi-exclamation-triangle',
        path: '/admin-dashboard/incidents',
        match: ['incidents']
      },
      { label: $localize`Schlösser`, icon: 'pi pi-lock', path: '/admin-dashboard/locks', match: ['locks'] },
      { label: $localize`Protokoll`, icon: 'pi pi-history', path: '/admin-dashboard/audit', match: ['audit'] },
      { label: $localize`Profil`, icon: 'pi pi-user', path: '/admin-dashboard/profile', match: ['profile'] }
    ];
  }
}

import { Component, DestroyRef, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { takeUntilDestroyed } from '@angular/core/rxjs-interop';

import { MegaMenuItem } from 'primeng/api';
import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthService } from '@core/services/auth.service';
import { MegaMenuModule } from 'primeng/megamenu';
import { Router, RouterModule, NavigationEnd } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { ConfirmationService } from 'primeng/api';
import { filter } from 'rxjs/operators';
import { IncidentService } from '@features/incidents/incident.service';

@Component({
    selector: 'app-admin-shell',
    imports: [RouterModule, ToastModule, MegaMenuModule, ConfirmDialogModule],
    templateUrl: './admin-shell.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './admin-shell.component.css'
})
export class AdminShellComponent implements OnInit {
  items: MegaMenuItem[] = [];
  /** Open + in-progress incidents, shown next to "Meldungen"; refreshed on every navigation. */
  unresolvedIncidents = 0;

  constructor(
    private router: Router,
    private messageService: MessageService,
    private authService: AuthService,
    private confirmationService: ConfirmationService,
    private destroyRef: DestroyRef,
    private incidentService: IncidentService
  ) {}

  ngOnInit(): void {
    const message = sessionStorage.getItem('loginSuccessMessage');

    if (message) {
      setTimeout(() => {
        this.messageService.add({
          key: 'main',
          severity: 'success',
          summary: 'Erfolg',
          detail: message
        });
      }, 0);
      sessionStorage.removeItem('loginSuccessMessage');
    }

    this.buildMenu();
    this.loadIncidentCount();

    // Rebuild on every navigation so the active-menu highlight (isRouteActive) tracks the current route.
    this.router.events
      .pipe(
        filter(event => event instanceof NavigationEnd),
        takeUntilDestroyed(this.destroyRef)
      )
      .subscribe(() => {
        this.buildMenu();
        this.loadIncidentCount();
      });
  }

  private loadIncidentCount(): void {
    this.incidentService.unresolvedCount()
      .pipe(takeUntilDestroyed(this.destroyRef))
      .subscribe({
        next: count => {
          if (count === this.unresolvedIncidents) return;
          this.unresolvedIncidents = count;
          this.buildMenu();
        },
        error: () => {}
      });
  }

  private isRouteActive(prefixes: string[]): boolean {
    const currentUrl = this.router.url;
    return prefixes.some(prefix => new RegExp(`/${prefix}(/|$)`).test(currentUrl));
  }

  private buildMenu(): void {
    this.items = [
      {
        label: 'Cubes',
        icon: 'pi pi-fw pi-building',
        routerLink: 'studios',
        styleClass: this.isRouteActive(['studios', 'studio-details']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: 'Users',
        icon: 'pi pi-fw pi-users',
        routerLink: 'users',
        styleClass: this.isRouteActive(['users']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: 'Buchungen',
        icon: 'pi pi-fw pi-folder-open',
        routerLink: 'bookings',
        styleClass: this.isRouteActive(['bookings', 'booking-details', 'booking-confirmation']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: 'Kalender',
        icon: 'pi pi-fw pi-calendar',
        routerLink: 'calendar',
        styleClass: this.isRouteActive(['calendar']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: 'Gutscheine',
        icon: 'pi pi-fw pi-ticket',
        routerLink: 'vouchers',
        styleClass: this.isRouteActive(['vouchers']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: this.unresolvedIncidents > 0 ? `Meldungen (${this.unresolvedIncidents})` : 'Meldungen',
        icon: 'pi pi-fw pi-exclamation-triangle',
        routerLink: 'incidents',
        styleClass: this.isRouteActive(['incidents']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: 'Profil',
        icon: 'pi pi-fw pi-user',
        routerLink: 'profile',
        styleClass: this.isRouteActive(['profile', 'payment-history']) ? 'p-menuitem-link-active' : ''
      },
      {
        label: 'Schlösser',
        icon: 'pi pi-fw pi-lock'
      },
      {
        label: 'Logout',
        icon: 'pi pi-fw pi-sign-out',
        styleClass: 'logout-item',
        command: () => {
          this.confirmationService.confirm({
            message: 'Sind Sie sicher, dass Sie sich abmelden möchten?',
            header: 'Abmeldung bestätigen',
            icon: 'pi pi-exclamation-triangle',
            acceptLabel: 'Ja',
            rejectLabel: 'Abbrechen',
            accept: () => {
              this.authService.logout();
            }
          });
        }
      }
    ];
  }
}

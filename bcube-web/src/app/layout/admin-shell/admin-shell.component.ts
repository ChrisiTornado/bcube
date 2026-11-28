import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';

import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthService } from '@core/services/auth.service';
import { MainNavComponent, NavItem } from '@app/layout/main-nav/main-nav.component';
import { RouterModule } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { ConfirmationService } from 'primeng/api';

@Component({
    selector: 'app-admin-shell',
    imports: [RouterModule, ToastModule, MainNavComponent, ConfirmDialogModule],
    templateUrl: './admin-shell.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './admin-shell.component.css'
})
export class AdminShellComponent implements OnInit {
  readonly items: NavItem[] = [
    { label: 'Cubes', icon: 'pi pi-building', path: '/admin-dashboard/studios', match: ['studios', 'studio-details'] },
    { label: 'Users', icon: 'pi pi-users', path: '/admin-dashboard/users', match: ['users'] },
    { label: 'Buchungen', icon: 'pi pi-folder-open', path: '/admin-dashboard/bookings', match: ['bookings', 'booking-details'] },
    { label: 'Schlösser', icon: 'pi pi-lock' }
  ];

  constructor(
    private messageService: MessageService,
    private authService: AuthService,
    private confirmationService: ConfirmationService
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
  }

  confirmLogout(): void {
    this.confirmationService.confirm({
      message: 'Sind Sie sicher, dass Sie sich abmelden möchten?',
      header: 'Abmeldung bestätigen',
      icon: 'pi pi-exclamation-triangle',
      acceptLabel: 'Ja',
      rejectLabel: 'Abbrechen',
      accept: () => this.authService.logout()
    });
  }
}

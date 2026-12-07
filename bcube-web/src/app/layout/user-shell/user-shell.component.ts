import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';

import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthService } from '@core/services/auth.service';
import { MainNavComponent, NavItem } from '@app/layout/main-nav/main-nav.component';
import { RouterModule, Router } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { StudioService } from '@features/studios/studio.service';

@Component({
    selector: 'app-user-shell',
    imports: [
    ToastModule,
    ConfirmDialogModule,
    RouterModule,
    MainNavComponent
],
    templateUrl: './user-shell.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './user-shell.component.css'
})
export class UserShellComponent implements OnInit {
  items: NavItem[] = [];
  // "Mein Cube" only makes sense while there's exactly one studio to refer to - with several
  // studios "my cube" would be ambiguous, so the tab just doesn't appear.
  private showMyCubeTab = false;
  isLoggedIn = false;

  constructor(
    private router: Router,
    private messageService: MessageService,
    private authService: AuthService,
    private studioService: StudioService
  ) {}

  ngOnInit(): void {
    this.isLoggedIn = this.authService.isAuthenticated();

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

    this.studioService.getStudiosPagination(0, 1).subscribe(response => {
      this.showMyCubeTab = response.totalElements === 1;
      this.buildMenu();
    });

    this.buildMenu();
  }

  private buildMenu(): void {
    this.items = [
      { label: 'Cubes', icon: 'pi pi-building', path: '/studios', match: ['studios', 'studio-details'] },
      ...(this.showMyCubeTab
        ? [{ label: 'Mein Cube', icon: 'pi pi-star', path: '/my-cube', match: ['my-cube'] }]
        : []),
      { label: 'Buchungen', icon: 'pi pi-folder-open', path: '/calendar', match: ['calendar', 'bookings', 'booking-details'] },
      // On phones the header avatar is replaced by this tab.
      ...(this.isLoggedIn
        ? [{ label: 'Profil', icon: 'pi pi-user', path: '/profile', match: ['profile', 'payment-history'], mobileOnly: true }]
        : [])
    ];
  }

  /** Current page as ?returnUrl=, so signing in from here lands back on it (see authGuard). */
  get authQueryParams(): { returnUrl: string } {
    return { returnUrl: this.router.url };
  }

  get avatarLabel(): string {
    const user = this.authService.getUser();
    const source = [user?.firstName, user?.lastName].filter(Boolean).join(' ').trim() || user?.email || 'B';

    return source
      .split(/[\s@._-]+/)
      .filter(Boolean)
      .slice(0, 2)
      .map(part => part[0]?.toUpperCase() ?? '')
      .join('');
  }
}

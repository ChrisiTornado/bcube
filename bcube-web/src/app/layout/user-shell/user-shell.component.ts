import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';

import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthService } from '@core/services/auth.service';
import { MainNavComponent, NavItem } from '@app/layout/main-nav/main-nav.component';
import { RouterModule, Router } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { StudioService } from '@features/studios/studio.service';
import { chooseLanguage, currentLanguage } from '@core/i18n/language';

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
  // "My Cube" only makes sense while there's exactly one studio to refer to - with several
  // studios "my cube" would be ambiguous, so the tab just doesn't appear.
  private showMyCubeTab = false;
  private menu: NavItem[] = [];
  private menuForLoggedIn: boolean | null = null;

  /** Read live: signing out keeps this shell (profile -> studios), so the header must follow. */
  get isLoggedIn(): boolean {
    return this.authService.isAuthenticated();
  }

  get items(): NavItem[] {
    if (this.menuForLoggedIn !== this.isLoggedIn) this.buildMenu();
    return this.menu;
  }

  constructor(
    private router: Router,
    private messageService: MessageService,
    private authService: AuthService,
    private studioService: StudioService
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

    this.studioService.getStudiosPagination(0, 1).subscribe(response => {
      this.showMyCubeTab = response.totalElements === 1;
      this.buildMenu();
    });

    this.buildMenu();
  }

  private buildMenu(): void {
    this.menuForLoggedIn = this.isLoggedIn;
    this.menu = [
      { label: $localize`Cubes`, icon: 'pi pi-building', path: '/studios', match: ['studios', 'studio-details'] },
      ...(this.showMyCubeTab
        ? [{ label: $localize`Mein Cube`, icon: 'pi pi-star', path: '/my-cube', match: ['my-cube'] }]
        : []),
      { label: $localize`Buchungen`, icon: 'pi pi-folder-open', path: '/calendar', match: ['calendar', 'bookings', 'booking-details'] },
      // On phones the header avatar is replaced by this tab.
      ...(this.isLoggedIn
        ? [{ label: $localize`Profil`, icon: 'pi pi-user', path: '/profile', match: ['profile'], mobileOnly: true }]
        : [])
    ];
  }

  /** Guests switch between Deutsch and English here; signed in it's in the profile. */
  get otherLanguageCode(): string {
    return currentLanguage() === 'en' ? 'DE' : 'EN';
  }

  get otherLanguageLabel(): string {
    return currentLanguage() === 'en' ? 'Auf Deutsch anzeigen' : 'Show in English';
  }

  switchLanguage(): void {
    chooseLanguage(currentLanguage() === 'en' ? 'de' : 'en');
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

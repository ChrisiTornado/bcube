import { ChangeDetectionStrategy, Component, signal } from '@angular/core';
import { RouterModule } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { DrawerModule } from 'primeng/drawer';
import { ToastModule } from 'primeng/toast';
import { MainNavComponent, NavItem } from '@app/layout/main-nav/main-nav.component';
import { AdminShellComponent } from './admin-shell.component';

/** Admin pages that get a tab of their own on a phone; everything else is under "Mehr". */
const PRIMARY_TABS = ['studios', 'bookings', 'incidents'];

/**
 * The admin area on a phone: three tabs for what is used most, and "Mehr" opening a sheet with
 * the other pages and the logout (nine entries do not fit a tab bar). Items, incident count and
 * logout are the desktop shell's.
 */
@Component({
  selector: 'app-admin-shell-mobile',
  imports: [RouterModule, ToastModule, ConfirmDialogModule, DrawerModule, MainNavComponent],
  templateUrl: './admin-shell.mobile.component.html',
  styleUrl: './admin-shell.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class AdminShellMobileComponent extends AdminShellComponent {
  readonly moreOpen = signal(false);
  readonly moreTitle = $localize`Mehr`;

  get tabs(): NavItem[] {
    return this.items.filter(item => PRIMARY_TABS.some(page => item.path?.endsWith(`/${page}`)));
  }

  get moreItems(): NavItem[] {
    return this.items.filter(item => !this.tabs.includes(item));
  }

  logout(): void {
    this.moreOpen.set(false);
    this.confirmLogout();
  }
}

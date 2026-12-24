import { ChangeDetectionStrategy, Component, ElementRef, viewChild } from '@angular/core';
import { RouterModule } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { ToastModule } from 'primeng/toast';
import { PullToRefreshDirective } from '@shared/ui/pull-to-refresh/pull-to-refresh.directive';
import { MainNavComponent, NavItem } from '@app/layout/main-nav/main-nav.component';
import { AdminShellComponent } from './admin-shell.component';
import { PATTERNS } from '@shared/util/validation-patterns';

/** Admin pages that get a tab of their own on a phone; everything else is under "Mehr". */
const PRIMARY_TABS = ['calendar', 'studios', 'incidents'];

/**
 * The admin area on a phone: three tabs for what is used most, and "Mehr" opening a bottom sheet
 * with the other pages as tiles and the logout. The sheet is a native modal dialog: it lies above
 * everything, keeps the focus inside and closes with back/Escape or a tap beside it. Items,
 * incident count and logout are the desktop shell's.
 */
@Component({
  selector: 'app-admin-shell-mobile',
  imports: [PullToRefreshDirective, RouterModule, ToastModule, ConfirmDialogModule, MainNavComponent],
  templateUrl: './admin-shell.mobile.component.html',
  styleUrl: './admin-shell.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class AdminShellMobileComponent extends AdminShellComponent {
  private readonly sheet = viewChild.required<ElementRef<HTMLDialogElement>>('sheet');

  get tabs(): NavItem[] {
    return this.items.filter(item => PRIMARY_TABS.some(page => item.path?.endsWith(`/${page}`)));
  }

  get moreItems(): NavItem[] {
    return this.items.filter(item => !this.tabs.includes(item));
  }

  /** "Mehr" is the current tab while one of its pages is open. */
  get moreActive(): boolean {
    return this.moreItems.some(item => this.isCurrent(item));
  }

  isCurrent(item: NavItem): boolean {
    const segments = this.router.url.split(PATTERNS.queryOrHash)[0].split('/');
    return !!item.match?.some(segment => segments.includes(segment));
  }

  openMore(): void {
    this.sheet().nativeElement.showModal();
  }

  closeMore(): void {
    this.sheet().nativeElement.close();
  }

  /** A tap on the dimmed page lands on the dialog element itself, one inside the sheet does not. */
  onSheetClick(event: MouseEvent): void {
    if (event.target === this.sheet().nativeElement) this.closeMore();
  }

  logout(): void {
    this.closeMore();
    this.confirmLogout();
  }
}

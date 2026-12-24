import { ChangeDetectionStrategy, Component } from '@angular/core';
import { VisitGateComponent } from '@features/bookings/visit-gate/visit-gate.component';
import { RouterModule } from '@angular/router';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { ToastModule } from 'primeng/toast';
import { PullToRefreshDirective } from '@shared/ui/pull-to-refresh/pull-to-refresh.directive';
import { MainNavComponent } from '@app/layout/main-nav/main-nav.component';
import { UserShellComponent } from './user-shell.component';
import { MenuModule } from 'primeng/menu';

/**
 * The user area on a phone: a slim top bar (logo, sign-in or language), the page edge to edge,
 * and the navigation as the fixed bottom tab bar. Menu, session message and language switch are
 * the desktop shell's - only template and styles differ.
 */
@Component({
  selector: 'app-user-shell-mobile',
  imports: [PullToRefreshDirective, MenuModule, ToastModule, ConfirmDialogModule, RouterModule, MainNavComponent, VisitGateComponent],
  templateUrl: './user-shell.mobile.component.html',
  styleUrl: './user-shell.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class UserShellMobileComponent extends UserShellComponent {}

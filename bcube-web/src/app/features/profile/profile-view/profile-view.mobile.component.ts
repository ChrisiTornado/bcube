import { ChangeDetectionStrategy, Component } from '@angular/core';
import { RouterModule } from '@angular/router';
import { ConfirmationService, MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { DialogModule } from 'primeng/dialog';
import { ToastModule } from 'primeng/toast';
import { ProfileViewComponent } from './profile-view.component';

/**
 * The profile on a phone: the account and info entries as one tappable list (like the app's
 * settings screen) instead of a grid of tiles; cards and language open as bottom sheets. What
 * each entry does is the desktop view's.
 */
@Component({
  selector: 'app-profile-view-mobile',
  imports: [RouterModule, ButtonModule, ToastModule, ConfirmDialogModule, DialogModule],
  templateUrl: './profile-view.mobile.component.html',
  styleUrl: './profile-view.mobile.component.css',
  changeDetection: ChangeDetectionStrategy.Eager,
  providers: [MessageService, ConfirmationService]
})
export class ProfileViewMobileComponent extends ProfileViewComponent {}

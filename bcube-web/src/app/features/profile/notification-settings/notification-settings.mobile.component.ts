import { ChangeDetectionStrategy, Component } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { ToggleSwitchModule } from 'primeng/toggleswitch';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { NotificationSettingsComponent } from './notification-settings.component';

/** Reminder settings on a phone: the desktop markup (one switch), sized for touch. */
@Component({
  selector: 'app-notification-settings-mobile',
  imports: [FormsModule, ToastModule, ToggleSwitchModule, BackButtonComponent],
  templateUrl: './notification-settings.component.html',
  styleUrls: ['./notification-settings.component.css', './notification-settings.mobile.component.css'],
  changeDetection: ChangeDetectionStrategy.Eager,
  providers: [MessageService]
})
export class NotificationSettingsMobileComponent extends NotificationSettingsComponent {}

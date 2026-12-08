import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { finalize } from 'rxjs';
import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { ToggleSwitchModule } from 'primeng/toggleswitch';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { extractErrorMessage } from '@shared/util/error-message.util';

/** The notification options (from the profile's "Benachrichtigungen"). Same options as the app's screen. */
@Component({
  selector: 'app-notification-settings',
  imports: [FormsModule, ToastModule, ToggleSwitchModule, BackButtonComponent],
  templateUrl: './notification-settings.component.html',
  styleUrl: './notification-settings.component.css',
  changeDetection: ChangeDetectionStrategy.Eager,
  providers: [MessageService]
})
export class NotificationSettingsComponent implements OnInit {
  loading = true;
  saving = false;
  bookingReminders = true;

  constructor(
    private readonly authService: AuthService,
    private readonly userService: UserService,
    private readonly messageService: MessageService,
    private readonly router: Router
  ) {}

  ngOnInit(): void {
    const user = this.authService.resolveStoredUser();
    if (!user?.id) {
      this.loading = false;
      return;
    }
    this.userService.getById(user.id)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: loaded => this.bookingReminders = loaded.bookingReminders !== false,
        error: (e: HttpErrorResponse) => this.showError(e, $localize`Einstellungen konnten nicht geladen werden.`)
      });
  }

  setBookingReminders(enabled: boolean): void {
    this.saving = true;
    this.userService.updatePreferences(enabled)
      .pipe(finalize(() => this.saving = false))
      .subscribe({
        next: res => {
          this.bookingReminders = res.data.bookingReminders !== false;
          this.authService.persistUserUpdate({ bookingReminders: this.bookingReminders });
        },
        error: (e: HttpErrorResponse) => {
          this.bookingReminders = !enabled;
          this.showError(e, $localize`Einstellung konnte nicht gespeichert werden.`);
        }
      });
  }

  goBack(): void {
    const user = this.authService.resolveStoredUser();
    this.router.navigate([getDashboardPath(this.authService.isAdmin(user), 'profile')]);
  }

  private showError(e: HttpErrorResponse, fallback: string): void {
    this.messageService.add({ severity: 'error', summary: $localize`Fehler`, detail: extractErrorMessage(e, fallback) });
  }
}

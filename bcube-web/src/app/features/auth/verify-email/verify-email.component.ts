import { ChangeDetectionStrategy, ChangeDetectorRef, Component } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { finalize } from 'rxjs';
import { ButtonModule } from 'primeng/button';
import { InputOtpModule } from 'primeng/inputotp';
import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthContainerComponent } from '@features/auth/auth-container/auth-container.component';
import { AuthService } from '@core/services/auth.service';
import { EmailVerificationService } from '@core/services/email-verification.service';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { getPostLoginUrl } from '@features/auth/shared/auth-success.util';

/**
 * After an e-mail sign-up (or a changed address): the 6-digit code from the confirmation mail.
 * "Später" goes on to the cubes; booking stays blocked until the address is confirmed (the
 * server checks it), and the profile keeps offering this page.
 */
@Component({
  selector: 'app-verify-email',
  imports: [FormsModule, ButtonModule, InputOtpModule, ToastModule, AuthContainerComponent],
  templateUrl: './verify-email.component.html',
  styleUrls: ['./verify-email.component.css'],
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class VerifyEmailComponent {
  readonly title = $localize`E-Mail-Adresse bestätigen`;
  readonly email = this.auth.getUser()?.email ?? '';
  code = '';
  confirming = false;
  resending = false;
  error = '';

  constructor(
    private readonly auth: AuthService,
    private readonly verification: EmailVerificationService,
    private readonly router: Router,
    private readonly messages: MessageService,
    private readonly cdr: ChangeDetectorRef
  ) {
    if (!this.auth.isAuthenticated()) {
      this.router.navigateByUrl('/login');
    }
  }

  get complete(): boolean {
    return /^\d{6}$/.test(this.code ?? '');
  }

  confirm(): void {
    if (!this.complete || this.confirming) return;
    this.confirming = true;
    this.error = '';
    this.verification.confirm(this.code)
      .pipe(finalize(() => { this.confirming = false; this.cdr.markForCheck(); }))
      .subscribe({
        next: () => {
          const user = this.auth.persistUserUpdate({ emailVerified: true });
          this.messages.add({ key: 'main', severity: 'success', summary: $localize`Bestätigt`, detail: $localize`Deine E-Mail-Adresse ist bestätigt. Du kannst jetzt buchen.` });
          this.router.navigateByUrl(getPostLoginUrl(this.auth, user ?? this.auth.getUser()!));
        },
        error: (e: HttpErrorResponse) => {
          this.error = extractErrorMessage(e, $localize`Der Code konnte nicht geprüft werden.`);
          this.code = '';
        }
      });
  }

  resend(): void {
    if (this.resending) return;
    this.resending = true;
    this.error = '';
    this.verification.resend()
      .pipe(finalize(() => { this.resending = false; this.cdr.markForCheck(); }))
      .subscribe({
        next: () => this.messages.add({ key: 'main', severity: 'success', summary: $localize`Gesendet`, detail: $localize`Wir haben dir einen neuen Code geschickt.` }),
        error: (e: HttpErrorResponse) => {
          this.error = extractErrorMessage(e, $localize`Der Code konnte nicht gesendet werden.`);
        }
      });
  }

  later(): void {
    const user = this.auth.getUser();
    this.router.navigateByUrl(user ? getPostLoginUrl(this.auth, user) : '/studios');
  }
}

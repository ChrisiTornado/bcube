import { ChangeDetectionStrategy, ChangeDetectorRef, Component } from '@angular/core';
import { FormsModule } from '@angular/forms';
import { Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { Observable, finalize } from 'rxjs';
import { ButtonModule } from 'primeng/button';
import { InputOtpModule } from 'primeng/inputotp';
import { MessageService } from 'primeng/api';
import { ToastModule } from 'primeng/toast';
import { AuthContainerComponent } from '@features/auth/auth-container/auth-container.component';
import { AuthService } from '@core/services/auth.service';
import { EmailVerificationService } from '@core/services/email-verification.service';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { handleAuthSuccess } from '@features/auth/shared/auth-success.util';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { PATTERNS } from '@shared/util/validation-patterns';

/**
 * The 6-digit code from the mail. Two cases, never skippable:
 * - after registering (no session): the code signs in; without it there is no way in.
 * - a new address from the profile (signed in): it counts once the code is entered.
 */
@Component({
  selector: 'app-verify-email',
  imports: [FormsModule, ButtonModule, InputOtpModule, ToastModule, AuthContainerComponent],
  templateUrl: './verify-email.component.html',
  styleUrls: ['./verify-email.component.css'],
  changeDetection: ChangeDetectionStrategy.OnPush
})
export class VerifyEmailComponent {
  /** true: a new address from the profile; false: a new account. */
  readonly change: boolean;
  readonly email: string;
  readonly title: string;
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
    const user = this.auth.isAuthenticated() ? this.auth.getUser() : null;
    this.change = !!user;
    this.email = (user ? user.pendingEmail : EmailVerificationService.pendingSignUp()) ?? '';
    this.title = this.change ? $localize`Neue E-Mail-Adresse bestätigen` : $localize`E-Mail-Adresse bestätigen`;
    if (!this.email) {
      // Nothing to confirm (e.g. reloaded after it was done): back where this belongs.
      this.router.navigateByUrl(user ? getDashboardPath(this.auth.isAdmin(user), 'profile') : '/login');
    }
  }

  get complete(): boolean {
    return PATTERNS.sixDigits.test(this.code ?? '');
  }

  confirm(): void {
    if (!this.complete || this.confirming) return;
    this.confirming = true;
    this.error = '';
    if (this.change) {
      this.run(this.verification.confirmChange(this.code), res => {
        this.auth.persistUserUpdate({ email: res.data.email, pendingEmail: null, emailVerified: true });
        this.messages.add({ key: 'main', severity: 'success', summary: $localize`Gespeichert`, detail: $localize`Deine neue E-Mail-Adresse ist bestätigt.` });
        this.toProfile();
      });
    } else {
      this.run(this.verification.confirmSignUp(this.email, this.code), res => {
        EmailVerificationService.forgetSignUp();
        handleAuthSuccess(res, this.auth, this.router);
      });
    }
  }

  private run<T>(request: Observable<T>, done: (res: T) => void): void {
    request
      .pipe(finalize(() => { this.confirming = false; this.cdr.markForCheck(); }))
      .subscribe({
        next: done,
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
    (this.change ? this.verification.resendChange() : this.verification.resendSignUp(this.email))
      .pipe(finalize(() => { this.resending = false; this.cdr.markForCheck(); }))
      .subscribe({
        next: () => this.messages.add({ key: 'main', severity: 'success', summary: $localize`Gesendet`, detail: $localize`Wir haben dir einen neuen Code geschickt.` }),
        error: (e: HttpErrorResponse) => {
          this.error = extractErrorMessage(e, $localize`Der Code konnte nicht gesendet werden.`);
        }
      });
  }

  /** Sign-up: back to the login (the account stays locked until the code). Change: keep the old address. */
  back(): void {
    if (!this.change) {
      EmailVerificationService.forgetSignUp();
      this.router.navigateByUrl('/login');
      return;
    }
    this.verification.cancelChange().subscribe({ next: () => {}, error: () => {} });
    this.auth.persistUserUpdate({ pendingEmail: null });
    this.toProfile();
  }

  private toProfile(): void {
    const user = this.auth.getUser();
    this.router.navigateByUrl(getDashboardPath(!!user && this.auth.isAdmin(user), 'profile'));
  }
}

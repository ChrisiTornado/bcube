import { Component, OnInit, ChangeDetectionStrategy, ChangeDetectorRef } from '@angular/core';
import { AppleSignInService } from '@core/services/apple-sign-in.service';
import { AuthService } from '@core/services/auth.service';
import { AbstractControl, FormBuilder, FormGroup, Validators } from "@angular/forms";
import { ActivatedRoute, Router } from '@angular/router';

import { RouterModule } from '@angular/router';
import { ButtonModule } from "primeng/button";
import { finalize } from "rxjs";
import { HttpErrorResponse } from '@angular/common/http';
import { AuthContainerComponent } from '@features/auth/auth-container/auth-container.component';
import { ReactiveFormsModule } from '@angular/forms';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { ApiResponse } from '@models/responses/api-response';
import { JwtResponse } from '@models/responses/user/jwt-response';
import { LoginRequest } from '@models/requests/user/login-request';
import { ToastModule } from 'primeng/toast';
import { MessageService } from 'primeng/api';
import { InputTextModule } from 'primeng/inputtext';
import { handleAuthSuccess } from '@features/auth/shared/auth-success.util';
import { rememberReturnUrl } from '@shared/util/auth-return-url.util';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { EmailVerificationService } from '@core/services/email-verification.service';
import { environment } from '@environments/environment';
import { AppValidators } from '@shared/util/validators.util';
import { formatErrorMessage } from '@shared/util/validators.util';

@Component({
    selector: 'app-login',
    imports: [LoadingSpinnerComponent, RouterModule, ButtonModule, AuthContainerComponent, ReactiveFormsModule, ToastModule, InputTextModule],
    templateUrl: './login.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './login.component.css'
})
export class LoginComponent implements OnInit {
  loginForm!: FormGroup;
  loading!: boolean;
  submitted: boolean = false;

  constructor(private fb: FormBuilder, private messageService: MessageService, private auth: AuthService, private router: Router, private route: ActivatedRoute,
              readonly apple: AppleSignInService, private readonly cdr: ChangeDetectorRef) { }

  appleLoading = false;

  ngOnInit(): void {
    // Set by authGuard / the guest "Anmelden" buttons - remembered so the user lands back on that
    // page afterwards, including across the Google OAuth round trip.
    rememberReturnUrl(this.route.snapshot.queryParamMap.get('returnUrl'));

    this.loginForm = this.fb.group({
      email: [null, [Validators.required, AppValidators.email]],
      password: [null, Validators.required]
    });

    const sessionExpiredMessage = sessionStorage.getItem('sessionExpiredMessage');
    if (sessionExpiredMessage) {
      setTimeout(() => {
        this.messageService.add({
          key: 'main',
          severity: 'warn',
          summary: $localize`Sitzung abgelaufen`,
          detail: sessionExpiredMessage
        });
      });
      sessionStorage.removeItem('sessionExpiredMessage');
    }
  }

  login(): void {
    this.submitted = true;
    if (this.loginForm.invalid) return;

    this.loading = true;
    this.loginForm.disable();

    const payload: LoginRequest = {
      email: this.email.value,
      password: this.password.value
    };

    this.auth.login(payload)
      .pipe(finalize(() => {
        this.loading = false
        this.loginForm.enable();
      }))
      .subscribe({
        next: (res: ApiResponse<JwtResponse>) => handleAuthSuccess(res, this.auth, this.router),
        error: (e: HttpErrorResponse) => {
          // Right password, address not confirmed yet: the code page (the server sent a code).
          const pending = e.status === 403 ? e.error?.data : null;
          if (pending?.verificationRequired && pending.email) {
            EmailVerificationService.rememberSignUp(pending.email);
            this.router.navigateByUrl('/auth/verify-email');
            return;
          }
          const message = extractErrorMessage(e, $localize`Ein unbekannter Fehler ist aufgetreten.`);
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: $localize`Fehler`,
            detail: message
          });
        }
      });
  }

  resetPasswort() {
    this.router.navigate(['/auth/email-reset']).then(() => {
    });
  }

  loginWithGoogle(): void {
    window.location.href = environment.oauthGoogleUrl;
  }

  async loginWithApple(): Promise<void> {
    if (this.appleLoading) return;
    this.appleLoading = true;
    try {
      handleAuthSuccess(await this.apple.signIn(), this.auth, this.router);
    } catch (e) {
      // Closing Apple's popup is no error worth a message.
      const closed = (e as { error?: string })?.error === 'popup_closed_by_user';
      if (!closed) {
        this.messageService.add({
          severity: 'error', summary: $localize`Fehler`,
          detail: e instanceof HttpErrorResponse ? extractErrorMessage(e, $localize`Die Anmeldung mit Apple ist fehlgeschlagen.`) : $localize`Die Anmeldung mit Apple ist fehlgeschlagen.`
        });
      }
    } finally {
      this.appleLoading = false;
      this.cdr.markForCheck();
    }
  }

  get emailError(): string {
    return formatErrorMessage(this.loginForm.get('email')!) ?? $localize`E-Mail-Adresse ist erforderlich`;
  }

  invalid(name: string): boolean {
    return this.submitted && this.loginForm.get(name)!.invalid;
  }

  get email(): AbstractControl {
    return this.loginForm.get('email')!;
  }

  get password(): AbstractControl {
    return this.loginForm.get('password')!;
  }
}
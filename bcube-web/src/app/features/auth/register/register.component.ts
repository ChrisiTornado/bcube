import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { AuthService } from '@core/services/auth.service';
import { AbstractControl, FormBuilder, FormGroup, Validators } from "@angular/forms";
import { ActivatedRoute, Router } from '@angular/router';

import { RouterModule } from '@angular/router';
import { AuthContainerComponent } from '@features/auth/auth-container/auth-container.component';
import { ButtonModule } from "primeng/button";
import { ReactiveFormsModule } from '@angular/forms';
import { MessageService } from "primeng/api";
import { finalize } from "rxjs";
import { HttpErrorResponse } from '@angular/common/http';
import { LoadingSpinnerComponent } from '@shared/ui/loading-spinner/loading-spinner.component';
import { RegisterRequest } from '@models/requests/user/register-request';
import { InputTextModule } from 'primeng/inputtext';
import { EmailVerificationService } from '@core/services/email-verification.service';
import { rememberReturnUrl } from '@shared/util/auth-return-url.util';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { formErrorMessage } from '@shared/util/form-errors.util';
import { AppValidators } from '@shared/util/validators.util';

@Component({
    selector: 'app-register',
    imports: [InputTextModule, LoadingSpinnerComponent, RouterModule, AuthContainerComponent, ButtonModule, ReactiveFormsModule],
    templateUrl: './register.component.html',
    changeDetection: ChangeDetectionStrategy.Eager,
    styleUrl: './register.component.css'
})
export class RegisterComponent implements OnInit {
  registerForm!: FormGroup;
  loading!: boolean;
  submitted: boolean = false;

  constructor(private fb: FormBuilder, private messageService: MessageService, private auth: AuthService, private router: Router, private route: ActivatedRoute) { }

  ngOnInit(): void {
    // Set by authGuard / the guest "Anmelden" buttons - remembered so the user lands back on that
    // page afterwards, including across the Google OAuth round trip.
    rememberReturnUrl(this.route.snapshot.queryParamMap.get('returnUrl'));

    this.registerForm = this.fb.group({
      email: [null, [Validators.required, AppValidators.email]],
      password: [null, [Validators.required, Validators.minLength(8)]],
      firstName: [null, [Validators.required, AppValidators.name]],
      lastName: [null, [Validators.required, AppValidators.name]],
      phone: [null, [Validators.required, AppValidators.phone]],
      street: [null, [Validators.required, AppValidators.line, Validators.maxLength(100)]],
      plz: [null, [Validators.required, AppValidators.plz, Validators.maxLength(10)]],
      city: [null, [Validators.required, AppValidators.name, Validators.maxLength(60)]],
      country: [$localize`Österreich`, [Validators.required, AppValidators.name, Validators.maxLength(60)]],
      acceptTerms: [false, Validators.requiredTrue],
      confirmAdult: [false, Validators.requiredTrue]
    })
  }

  register(): void {
    this.submitted = true;
    if (this.registerForm.invalid) return;

    this.loading = true;
    this.registerForm.disable();

    const payload: RegisterRequest = {
      email: this.email.value,
      password: this.password.value,
      firstName: this.firstName.value,
      lastName: this.lastName.value,
      phone: this.phone.value,
      street: this.registerForm.value.street.trim(),
      plz: this.registerForm.value.plz.trim(),
      city: this.registerForm.value.city.trim(),
      country: this.registerForm.value.country.trim(),
      acceptTerms: true,
      confirmAdult: true
    };

    this.auth.register(payload)
      .pipe(finalize(() => {
        this.loading = false
        this.registerForm.enable();
      }
      ))
      .subscribe({
        // No session yet: the code from the mail comes first, and only it signs in.
        next: (res) => {
          EmailVerificationService.rememberSignUp(res.data.email);
          this.router.navigateByUrl('/auth/verify-email');
        },
        error: (e: HttpErrorResponse) => {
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

  /** Shown after the first submit: the field gets an orange border and the message below it. */
  invalid(name: string): boolean {
    return this.submitted && this.registerForm.get(name)!.invalid;
  }

  errorOf(name: string): string {
    return formErrorMessage(name, this.registerForm.get(name)!);
  }

  get email(): AbstractControl {
    return this.registerForm.get('email')!;
  }

  get password(): AbstractControl {
    return this.registerForm.get('password')!;
  }

  get firstName(): AbstractControl {
    return this.registerForm.get('firstName')!;
  }

  get lastName(): AbstractControl {
    return this.registerForm.get('lastName')!;
  }

  get phone(): AbstractControl {
    return this.registerForm.get('phone')!;
  }

  get confirmAdult(): AbstractControl {
    return this.registerForm.get('confirmAdult')!;
  }

  get acceptTerms(): AbstractControl {
    return this.registerForm.get('acceptTerms')!;
  }
}

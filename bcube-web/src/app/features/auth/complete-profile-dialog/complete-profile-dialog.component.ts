import { Component, EventEmitter, Input, OnInit, Output, ChangeDetectionStrategy } from '@angular/core';
import { AbstractControl, FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { DialogModule } from 'primeng/dialog';
import { RouterLink } from '@angular/router';
import { ButtonModule } from 'primeng/button';
import { InputTextModule } from 'primeng/inputtext';
import { RippleModule } from 'primeng/ripple';
import { MessageService } from 'primeng/api';
import { HttpErrorResponse } from '@angular/common/http';
import { finalize } from 'rxjs';
import { User } from '@models/user.model';
import { UpdateUserRequest } from '@models/requests/user/update-user-request';
import { UserService } from '@features/users/user.service';
import { AuthService } from '@core/services/auth.service';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { formErrorMessage } from '@shared/util/form-errors.util';
import { hasAddress } from '@shared/util/profile-complete.util';
import { AppValidators } from '@shared/util/validators.util';

/**
 * Shown when required fields are missing: after a Google sign-in (Google never hands over a
 * phone number or an address, occasionally no name) or for an account from before the address
 * was asked for. Mandatory and
 * non-dismissible - the account isn't usable app-wide without these - pre-filled with
 * whatever Google did provide so the user only has to fill the gaps.
 */
@Component({
  selector: 'app-complete-profile-dialog',
  imports: [DialogModule, ReactiveFormsModule, ButtonModule, InputTextModule, RippleModule, RouterLink],
  templateUrl: './complete-profile-dialog.component.html',
  changeDetection: ChangeDetectionStrategy.Eager,
  styleUrl: './complete-profile-dialog.component.css'
})
export class CompleteProfileDialogComponent implements OnInit {
  /** Size of the dialog; the phone view takes (almost) the whole screen. */
  readonly dialogStyle: Record<string, string> = { width: '460px' };

  @Input({ required: true }) user!: User;
  @Output() completed = new EventEmitter<User>();

  form!: FormGroup;
  loading = false;
  submitted = false;

  needsFirstName = false;
  needsLastName = false;
  needsPhone = false;
  needsAddress = false;
  /** The current terms (and the age) are not accepted yet. */
  needsTerms = false;

  get needsProfile(): boolean {
    return this.needsFirstName || this.needsLastName || this.needsPhone || this.needsAddress;
  }

  constructor(
    private fb: FormBuilder,
    private userService: UserService,
    private authService: AuthService,
    private messageService: MessageService
  ) {}

  ngOnInit(): void {
    this.needsFirstName = !this.user.firstName;
    this.needsLastName = !this.user.lastName;
    this.needsPhone = !this.user.phone;
    // Not in the session (login only says whether the profile is complete): asked when incomplete.
    this.needsAddress = this.user.profileComplete === false && !hasAddress(this.user);
    this.needsTerms = this.user.termsAccepted === false;

    this.form = this.fb.group({
      email: [this.user.email ?? null],
      firstName: [this.user.firstName ?? null, this.needsFirstName ? [Validators.required, AppValidators.name] : []],
      lastName: [this.user.lastName ?? null, this.needsLastName ? [Validators.required, AppValidators.name] : []],
      phone: [this.user.phone ?? null, this.needsPhone ? [Validators.required, AppValidators.phone] : []],
      street: [this.user.street ?? null, this.needsAddress ? [Validators.required, AppValidators.line, Validators.maxLength(100)] : []],
      plz: [this.user.plz ?? null, this.needsAddress ? [Validators.required, AppValidators.plz, Validators.maxLength(10)] : []],
      city: [this.user.city ?? null, this.needsAddress ? [Validators.required, AppValidators.name, Validators.maxLength(60)] : []],
      country: [this.user.country ?? $localize`Österreich`, this.needsAddress ? [Validators.required, AppValidators.name, Validators.maxLength(60)] : []],
      acceptTerms: [false, this.needsTerms ? [Validators.requiredTrue] : []],
      confirmAdult: [false, this.needsTerms ? [Validators.requiredTrue] : []]
    });
  }

  submit(): void {
    this.submitted = true;
    if (this.form.invalid) return;

    this.loading = true;
    if (!this.needsProfile) {
      this.saveTerms(this.user);
      return;
    }

    const payload: UpdateUserRequest = {
      id: this.user.id,
      email: this.user.email,
      isAdmin: this.authService.isAdmin(this.user),
      firstName: this.firstName.value,
      lastName: this.lastName.value,
      phone: this.phone.value,
      street: (this.form.value.street ?? '').trim(),
      plz: (this.form.value.plz ?? '').trim(),
      city: (this.form.value.city ?? '').trim(),
      country: (this.form.value.country ?? '').trim()
    };

    this.userService.updateUser(payload)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: (res) => {
          const updated = this.authService.persistUserUpdate({
            firstName: res.data.firstName,
            lastName: res.data.lastName,
            phone: res.data.phone,
            street: res.data.street,
            plz: res.data.plz,
            city: res.data.city,
            country: res.data.country,
            profileComplete: true
          });
          if (this.needsTerms) {
            this.loading = true;
            this.saveTerms(updated ?? this.user);
          } else {
            this.completed.emit(updated ?? this.user);
          }
        },
        error: (e: HttpErrorResponse) => {
          this.messageService.add({
            key: 'main',
            severity: 'error',
            summary: $localize`Fehler`,
            detail: extractErrorMessage(e, $localize`Profil konnte nicht gespeichert werden.`)
          });
        }
      });
  }

  /** Records the consent; the account is usable from then on. */
  private saveTerms(user: User): void {
    this.userService.acceptTerms()
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: () => {
          const updated = this.authService.persistUserUpdate({ termsAccepted: true });
          this.completed.emit(updated ?? user);
        },
        error: (e: HttpErrorResponse) => this.messageService.add({
          key: 'main', severity: 'error', summary: $localize`Fehler`,
          detail: extractErrorMessage(e, $localize`Die Zustimmung konnte nicht gespeichert werden.`)
        })
      });
  }

  invalid(name: string): boolean {
    return this.submitted && this.form.get(name)!.invalid;
  }

  errorOf(name: string): string {
    return formErrorMessage(name, this.form.get(name)!);
  }

  get acceptTerms(): AbstractControl {
    return this.form.get('acceptTerms')!;
  }

  get confirmAdult(): AbstractControl {
    return this.form.get('confirmAdult')!;
  }

  get firstName(): AbstractControl {
    return this.form.get('firstName')!;
  }

  get lastName(): AbstractControl {
    return this.form.get('lastName')!;
  }

  get phone(): AbstractControl {
    return this.form.get('phone')!;
  }
}

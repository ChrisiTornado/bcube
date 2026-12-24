import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';
import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { ActivatedRoute, Router } from '@angular/router';
import { HttpErrorResponse } from '@angular/common/http';
import { finalize } from 'rxjs';
import { MessageService } from 'primeng/api';
import { ButtonModule } from 'primeng/button';
import { InputTextModule } from 'primeng/inputtext';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { User } from '@models/user.model';
import { UpdateUserRequest } from '@models/requests/user/update-user-request';
import { BackButtonComponent } from '@shared/ui/back-button/back-button.component';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { formErrorMessage } from '@shared/util/form-errors.util';
import { AppValidators } from '@shared/util/validators.util';

export type ProfileSection = 'personal' | 'address';

/**
 * One part of the own profile (route data `section`): the personal data (name, email, phone) or
 * the address. user-service takes the whole profile, so the other part is sent unchanged.
 * Same screens as the app's "Persönliche Daten" and "Adresse".
 */
@Component({
  selector: 'app-profile-edit',
  imports: [ReactiveFormsModule, ButtonModule, InputTextModule, BackButtonComponent],
  templateUrl: './profile-edit.component.html',
  styleUrl: './profile-edit.component.css',
  changeDetection: ChangeDetectionStrategy.Eager
})
export class ProfileEditComponent implements OnInit {
  readonly section: ProfileSection;
  readonly form: FormGroup;
  user: User | null;
  loading = true;
  saving = false;
  submitted = false;

  constructor(
    private readonly authService: AuthService,
    private readonly userService: UserService,
    private readonly messageService: MessageService,
    private readonly router: Router,
    route: ActivatedRoute,
    fb: FormBuilder
  ) {
    this.section = route.snapshot.data['section'] === 'address' ? 'address' : 'personal';
    this.user = this.authService.resolveStoredUser();
    this.form = fb.group({
      firstName: ['', [Validators.required, AppValidators.name]],
      lastName: ['', [Validators.required, AppValidators.name]],
      email: ['', [Validators.required, AppValidators.email]],
      phone: ['', [Validators.required, AppValidators.phone]],
      street: ['', [Validators.required, AppValidators.line, Validators.maxLength(100)]],
      plz: ['', [Validators.required, AppValidators.plz, Validators.maxLength(10)]],
      city: ['', [Validators.required, AppValidators.name, Validators.maxLength(60)]],
      country: [$localize`Österreich`, [Validators.required, AppValidators.name, Validators.maxLength(60)]]
    });
  }

  get title(): string {
    return this.section === 'personal' ? $localize`Persönliche Daten` : $localize`Adresse`;
  }

  /** Google-supplied name and email are not editable; phone and address are. */
  get isGoogleAccount(): boolean {
    return this.user?.authProvider === 'GOOGLE' || this.user?.authProvider === 'APPLE';
  }

  ngOnInit(): void {
    this.fill(this.user);
    if (!this.user?.id) {
      this.loading = false;
      return;
    }
    this.userService.getById(this.user.id)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: loaded => {
          this.user = { ...this.user!, ...loaded, role: this.user?.role ?? loaded.role ?? 'USER' };
          this.fill(this.user);
        },
        error: (e: HttpErrorResponse) => this.showError(e, $localize`Das Profil konnte nicht geladen werden.`)
      });
  }

  invalid(name: string): boolean {
    return this.submitted && this.form.get(name)!.invalid;
  }

  errorOf(name: string): string {
    return formErrorMessage(name, this.form.get(name)!);
  }

  save(): void {
    if (!this.user?.id) return;
    this.submitted = true;
    // Only this section's fields count; the other part is what the server has.
    const fields = this.section === 'personal' ? ['firstName', 'lastName', 'email', 'phone'] : ['street', 'plz', 'city', 'country'];
    if (fields.some(name => this.form.get(name)!.invalid)) return;

    const v = this.form.getRawValue();
    const payload: UpdateUserRequest = {
      id: this.user.id,
      isAdmin: this.authService.isAdmin(this.user),
      email: v.email.trim(),
      firstName: v.firstName.trim(),
      lastName: v.lastName.trim(),
      phone: v.phone.trim(),
      street: v.street.trim(),
      plz: v.plz.trim(),
      city: v.city.trim(),
      country: v.country.trim()
    };
    this.saving = true;
    this.userService.updateUser(payload)
      .pipe(finalize(() => this.saving = false))
      .subscribe({
        next: (res) => {
          const { id, isAdmin, ...patch } = payload;
          // A new address counts once its code is entered: until then the server keeps the old one.
          const pendingEmail = res?.data?.pendingEmail ?? null;
          this.authService.persistUserUpdate({ ...patch, email: res?.data?.email ?? patch.email, pendingEmail, profileComplete: true });
          if (pendingEmail) {
            this.router.navigateByUrl('/auth/verify-email');
            return;
          }
          this.messageService.add({
            key: 'main', severity: 'success', summary: $localize`Gespeichert`,
            detail: this.section === 'personal' ? $localize`Deine persönlichen Daten wurden gespeichert.` : $localize`Deine Adresse wurde gespeichert.`
          });
          this.goBack();
        },
        error: (e: HttpErrorResponse) => this.showError(e, $localize`Das Profil konnte nicht gespeichert werden.`)
      });
  }

  goBack(): void {
    this.router.navigate([getDashboardPath(this.authService.isAdmin(this.user), 'profile')]);
  }

  private fill(user: User | null): void {
    if (!user) return;
    this.form.patchValue({
      firstName: user.firstName ?? '', lastName: user.lastName ?? '', email: user.email ?? '', phone: user.phone ?? '',
      street: user.street ?? '', plz: user.plz ?? '', city: user.city ?? '', country: user.country || $localize`Österreich`
    });
  }

  private showError(e: HttpErrorResponse, fallback: string): void {
    this.messageService.add({ key: 'main', severity: 'error', summary: $localize`Fehler`, detail: extractErrorMessage(e, fallback) });
  }
}

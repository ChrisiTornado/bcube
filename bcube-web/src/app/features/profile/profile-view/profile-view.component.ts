import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';

import { FormBuilder, FormGroup, ReactiveFormsModule, Validators } from '@angular/forms';
import { Router, RouterModule } from '@angular/router';
import { finalize } from 'rxjs';
import { HttpErrorResponse } from '@angular/common/http';
import { ButtonModule } from 'primeng/button';
import { ToastModule } from 'primeng/toast';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { InputTextModule } from 'primeng/inputtext';
import { DialogModule } from 'primeng/dialog';
import { PaymentService, SavedCard } from '@features/payments/payment.service';
import { MessageService, ConfirmationService } from 'primeng/api';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { User } from '@models/user.model';
import { UpdateUserRequest } from '@models/requests/user/update-user-request';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { getDashboardPath } from '@shared/util/dashboard-path.util';
import { formErrorMessage } from '@shared/util/form-errors.util';

@Component({
    selector: 'app-profile-view',
    imports: [
    RouterModule,
    ReactiveFormsModule,
    ButtonModule,
    ToastModule,
    ConfirmDialogModule,
    InputTextModule,
    DialogModule
],
    templateUrl: './profile-view.component.html',
    styleUrl: './profile-view.component.css',
    changeDetection: ChangeDetectionStrategy.Eager,
    providers: [MessageService, ConfirmationService]
})
export class ProfileViewComponent implements OnInit {
  user: User | null;
  displayName: string;
  initials: string;
  readonly profileForm: FormGroup;

  saving = false;
  deleting = false;
  loading = true;

  // Saved cards (stored at Stripe)
  cardsDialog = false;
  cardsLoading = false;
  savedCards: SavedCard[] = [];
  removingCardId: string | null = null;

  submitted = false;

  /** Google-supplied fields (name, email) aren't user-editable here - phone and address always are. */
  get isGoogleAccount(): boolean {
    return this.user?.authProvider === 'GOOGLE';
  }

  constructor(
    private readonly authService: AuthService,
    private readonly userService: UserService,
    private readonly router: Router,
    private readonly formBuilder: FormBuilder,
    private readonly messageService: MessageService,
    private readonly confirmationService: ConfirmationService,
    private readonly paymentService: PaymentService
  ) {
    this.user = this.authService.resolveStoredUser();
    this.displayName = this.buildDisplayName(this.user);
    this.initials = this.buildInitials(this.user);

    this.profileForm = this.formBuilder.group({
      firstName: [this.user?.firstName || '', Validators.required],
      lastName: [this.user?.lastName || '', Validators.required],
      email: [this.user?.email || '', [Validators.required, Validators.email]],
      phone: [this.user?.phone || '', Validators.required],
      street: [this.user?.street || '', [Validators.required, Validators.maxLength(100)]],
      plz: [this.user?.plz || '', [Validators.required, Validators.maxLength(10)]],
      city: [this.user?.city || '', [Validators.required, Validators.maxLength(60)]],
      country: [this.user?.country || 'Österreich', [Validators.required, Validators.maxLength(60)]]
    });
  }

  // ----- Saved cards -----

  openSavedCards(): void {
    this.cardsDialog = true;
    this.cardsLoading = true;
    this.paymentService.getSavedCards()
      .pipe(finalize(() => this.cardsLoading = false))
      .subscribe({
        next: cards => this.savedCards = cards,
        error: (e: HttpErrorResponse) => this.showError(e, 'Gespeicherte Karten konnten nicht geladen werden.')
      });
  }

  removeCard(card: SavedCard): void {
    this.confirmationService.confirm({
      header: 'Karte entfernen',
      message: `${this.cardLabel(card)} wird aus deinem Konto entfernt. Du kannst sie bei der nächsten Zahlung wieder speichern.`,
      acceptLabel: 'Entfernen',
      rejectLabel: 'Abbrechen',
      accept: () => {
        this.removingCardId = card.id;
        this.paymentService.removeSavedCard(card.id)
          .pipe(finalize(() => this.removingCardId = null))
          .subscribe({
            next: () => this.savedCards = this.savedCards.filter(c => c.id !== card.id),
            error: (e: HttpErrorResponse) => this.showError(e, 'Karte konnte nicht entfernt werden.')
          });
      }
    });
  }

  cardLabel(card: SavedCard): string {
    const brand = card.brand ? card.brand.charAt(0).toUpperCase() + card.brand.slice(1) : 'Karte';
    return `${brand} •••• ${card.last4}`;
  }

  cardExpiry(card: SavedCard): string {
    return `${String(card.expMonth).padStart(2, '0')}/${String(card.expYear).slice(-2)}`;
  }

  private showError(e: HttpErrorResponse, fallback: string): void {
    this.messageService.add({ severity: 'error', summary: 'Fehler', detail: extractErrorMessage(e, fallback) });
  }

  /** Shown after saving was tried: orange border and the message below the field. */
  invalid(name: string): boolean {
    return this.submitted && this.profileForm.get(name)!.invalid;
  }

  errorOf(name: string): string {
    return formErrorMessage(name, this.profileForm.get(name)!);
  }

  ngOnInit(): void {
    this.loadProfile();
  }

  goToPasswordFlow(): void {
    this.router.navigate(['/auth/email-reset'], {
      state: { returnUrl: this.router.url }
    });
  }

  saveProfile(): void {
    if (!this.user?.id) {
      this.messageService.add({
        severity: 'warn',
        summary: 'Nicht verfügbar',
        detail: 'Das Profil konnte nicht eindeutig geladen werden.'
      });
      return;
    }

    this.submitted = true;
    if (this.profileForm.invalid) {
      return;
    }

    const payload: UpdateUserRequest = {
      id: this.user.id,
      email: this.profileForm.value.email,
      firstName: this.profileForm.value.firstName,
      lastName: this.profileForm.value.lastName,
      phone: this.profileForm.value.phone,
      street: this.profileForm.value.street.trim(),
      plz: this.profileForm.value.plz.trim(),
      city: this.profileForm.value.city.trim(),
      country: this.profileForm.value.country.trim(),
      isAdmin: this.authService.isAdmin(this.user)
    };

    if (!this.authService.isAuthenticated()) {
      this.messageService.add({
        severity: 'error',
        summary: 'Fehler',
        detail: 'Deine Sitzung ist abgelaufen. Bitte melde dich erneut an.'
      });
      return;
    }

    this.saving = true;
    this.userService.updateUser(payload)
      .pipe(finalize(() => this.saving = false))
      .subscribe({
        next: () => {
          this.submitted = false;
          this.applyUserPatch({
            firstName: payload.firstName,
            lastName: payload.lastName,
            email: payload.email,
            phone: payload.phone,
            street: payload.street,
            plz: payload.plz,
            city: payload.city,
            country: payload.country,
            profileComplete: true
          });
          this.messageService.add({
            severity: 'success',
            summary: 'Gespeichert',
            detail: 'Deine Profildaten wurden aktualisiert.'
          });
        },
        error: (error: HttpErrorResponse) => {
          this.messageService.add({
            severity: 'error',
            summary: 'Fehler',
            detail: extractErrorMessage(error, 'Das Profil konnte nicht gespeichert werden.')
          });
        }
      });
  }

  openDeleteAccountDialog(): void {
    if (!this.user?.id) {
      return;
    }

    this.confirmationService.confirm({
      message: 'Möchtest du deinen Account wirklich löschen? Diese Aktion kann nicht rückgängig gemacht werden.',
      header: 'Account löschen',
      icon: 'pi pi-exclamation-triangle',
      acceptLabel: 'Ja, löschen',
      rejectLabel: 'Abbrechen',
      accept: () => this.deleteAccount()
    });
  }


  openNotifications(): void {
    this.router.navigate([getDashboardPath(this.authService.isAdmin(this.user), 'profile', 'notifications')]);
  }

  /** Signing out ends the sessions on every device (user-service revokes all of them). */
  openLogoutDialog(): void {
    this.confirmationService.confirm({
      message: 'Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.',
      header: 'Abmelden',
      icon: 'pi pi-sign-out',
      acceptLabel: 'Abmelden',
      rejectLabel: 'Abbrechen',
      accept: () => this.authService.logout()
    });
  }

  private deleteAccount(): void {
    if (!this.user?.id) {
      return;
    }

    this.deleting = true;
    this.userService.deleteOwnAccount()
      .pipe(finalize(() => this.deleting = false))
      .subscribe({
        next: () => {
          this.messageService.add({
            severity: 'success',
            summary: 'Account gelöscht',
            detail: 'Dein Account wurde entfernt.'
          });
          this.authService.logout();
        },
        error: (error: HttpErrorResponse) => {
          this.messageService.add({
            severity: 'error',
            summary: 'Fehler',
            detail: extractErrorMessage(error, 'Der Account konnte nicht gelöscht werden.')
          });
        }
      });
  }

  private loadProfile(): void {
    if (!this.user?.id) {
      this.loading = false;
      return;
    }

    this.userService.getById(this.user.id)
      .pipe(finalize(() => this.loading = false))
      .subscribe({
        next: (loadedUser) => {
          this.user = {
            ...this.user,
            ...loadedUser,
            role: this.user?.role ?? loadedUser.role ?? 'USER'
          };
          this.displayName = this.buildDisplayName(this.user);
          this.initials = this.buildInitials(this.user);
          this.profileForm.patchValue({
            firstName: this.user.firstName || '',
            lastName: this.user.lastName || '',
            email: this.user.email || '',
            phone: this.user.phone || '',
            street: this.user.street || '',
            plz: this.user.plz || '',
            city: this.user.city || '',
            country: this.user.country || 'Österreich'
          });
          this.applyUserPatch({
            email: this.user.email,
            firstName: this.user.firstName || '',
            lastName: this.user.lastName || '',
            phone: this.user.phone || '',
            authProvider: this.user.authProvider
          });
        },
        error: () => {
          this.messageService.add({
            severity: 'warn',
            summary: 'Profil nur lokal geladen',
            detail: 'Einige Profildaten konnten nicht frisch geladen werden.'
          });
        }
      });
  }

  /** Applies a partial profile update to both component state and persisted storage. */
  private applyUserPatch(patch: Partial<User>): void {
    const updatedUser = this.authService.persistUserUpdate(patch);
    if (!updatedUser) {
      return;
    }

    this.user = updatedUser;
    this.displayName = this.buildDisplayName(updatedUser);
    this.initials = this.buildInitials(updatedUser);
  }

  private buildDisplayName(user: User | null): string {
    if (!user) {
      return 'Dein Profil';
    }

    const fullName = [user.firstName, user.lastName].filter(Boolean).join(' ').trim();
    return fullName || user.email;
  }

  private buildInitials(user: User | null): string {
    const nameSource = [user?.firstName, user?.lastName].filter(Boolean).join(' ').trim() || user?.email || 'B';
    return nameSource
      .split(/[\s@._-]+/)
      .filter(Boolean)
      .slice(0, 2)
      .map(part => part[0]?.toUpperCase() ?? '')
      .join('');
  }
}

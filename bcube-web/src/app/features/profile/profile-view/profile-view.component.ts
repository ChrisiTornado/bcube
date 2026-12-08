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

  // Billing address
  billingDialog = false;
  savingBilling = false;
  billingSubmitted = false;
  readonly billingForm: FormGroup;

  savingReminders = false;
  exporting = false;

  /** Google-supplied fields (name, email) aren't user-editable here - only phone always is. */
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
      phone: [this.user?.phone || '', Validators.required]
    });
    this.billingForm = this.formBuilder.group({
      company: ['', Validators.maxLength(100)],
      vatId: ['', Validators.maxLength(20)],
      street: ['', Validators.maxLength(100)],
      plz: ['', Validators.maxLength(10)],
      city: ['', Validators.maxLength(60)],
      country: ['', Validators.maxLength(60)]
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

  // ----- Billing address -----

  get billingSummary(): string {
    const billing = this.user?.billingAddress;
    if (!billing) return 'Optional: Firma, UID-Nummer und Adresse für deine Rechnungen.';
    return [billing.company, billing.street && `${billing.street}, ${billing.plz} ${billing.city}`].filter(Boolean).join(' · ');
  }

  openBilling(): void {
    const billing = this.user?.billingAddress;
    this.billingSubmitted = false;
    this.billingForm.reset({
      company: billing?.company ?? '', vatId: billing?.vatId ?? '', street: billing?.street ?? '',
      plz: billing?.plz ?? '', city: billing?.city ?? '', country: billing?.country ?? 'Österreich'
    });
    this.billingDialog = true;
  }

  /** Street, postcode, city and country together or not at all; company/VAT ID need them. */
  get billingIncomplete(): boolean {
    const v = this.billingForm.value;
    const parts = [v.street, v.plz, v.city, v.country].filter((part: string) => part?.trim()).length;
    const business = !!(v.company?.trim() || v.vatId?.trim());
    return (parts > 0 && parts < 4) || (business && parts < 4);
  }

  saveBilling(clear = false): void {
    this.billingSubmitted = true;
    if (!clear && (this.billingForm.invalid || this.billingIncomplete)) return;
    const v = this.billingForm.value;
    const payload = clear ? {} : {
      company: v.company?.trim() || null, vatId: v.vatId?.trim() || null, street: v.street?.trim() || null,
      plz: v.plz?.trim() || null, city: v.city?.trim() || null, country: v.country?.trim() || null
    };
    // Only a country (the default) is no address.
    if (!clear && ![payload.company, payload.vatId, payload.street, payload.plz, payload.city].some(Boolean)) {
      return this.saveBilling(true);
    }
    this.savingBilling = true;
    this.userService.updateBilling(payload)
      .pipe(finalize(() => this.savingBilling = false))
      .subscribe({
        next: res => {
          this.user = { ...this.user!, billingAddress: res.data.billingAddress ?? null };
          this.billingDialog = false;
          this.messageService.add({ severity: 'success', summary: 'Gespeichert', detail: res.message });
        },
        error: (e: HttpErrorResponse) => this.showError(e, 'Rechnungsadresse konnte nicht gespeichert werden.')
      });
  }

  // ----- Email reminder -----

  toggleReminders(event: Event): void {
    const enabled = (event.target as HTMLInputElement).checked;
    this.savingReminders = true;
    this.userService.updatePreferences(enabled)
      .pipe(finalize(() => this.savingReminders = false))
      .subscribe({
        next: res => this.user = { ...this.user!, bookingReminders: res.data.bookingReminders },
        error: (e: HttpErrorResponse) => {
          (event.target as HTMLInputElement).checked = !enabled;
          this.showError(e, 'Einstellung konnte nicht gespeichert werden.');
        }
      });
  }

  // ----- Data export -----

  exportData(): void {
    this.exporting = true;
    this.userService.exportData()
      .pipe(finalize(() => this.exporting = false))
      .subscribe({
        next: blob => {
          const url = URL.createObjectURL(blob);
          const link = document.createElement('a');
          link.href = url;
          link.download = 'bcube-daten.json';
          link.click();
          URL.revokeObjectURL(url);
        },
        error: (e: HttpErrorResponse) => this.showError(e, 'Deine Daten konnten nicht exportiert werden.')
      });
  }

  // ----- Sign out everywhere -----

  openLogoutEverywhereDialog(): void {
    this.confirmationService.confirm({
      header: 'Auf allen Geräten abmelden',
      message: 'Du wirst auf allen Geräten abgemeldet, auch hier. Bereits geöffnete Sitzungen enden spätestens nach 15 Minuten.',
      acceptLabel: 'Abmelden',
      rejectLabel: 'Abbrechen',
      accept: () => this.authService.logoutEverywhere().subscribe({ error: () => {} })
    });
  }

  private showError(e: HttpErrorResponse, fallback: string): void {
    this.messageService.add({ severity: 'error', summary: 'Fehler', detail: extractErrorMessage(e, fallback) });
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

    if (this.profileForm.invalid) {
      this.profileForm.markAllAsTouched();
      return;
    }

    const payload: UpdateUserRequest = {
      id: this.user.id,
      email: this.profileForm.value.email,
      firstName: this.profileForm.value.firstName,
      lastName: this.profileForm.value.lastName,
      phone: this.profileForm.value.phone,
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
          this.applyUserPatch({
            firstName: payload.firstName,
            lastName: payload.lastName,
            email: payload.email,
            phone: payload.phone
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

  openPaymentInfo(): void {
    this.router.navigate([getDashboardPath(this.authService.isAdmin(this.user), 'payment-history')]);
  }

  openLogoutDialog(): void {
    this.confirmationService.confirm({
      message: 'Möchtest du dich wirklich ausloggen?',
      header: 'Logout bestätigen',
      icon: 'pi pi-sign-out',
      acceptLabel: 'Ja, ausloggen',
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
            phone: this.user.phone || ''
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

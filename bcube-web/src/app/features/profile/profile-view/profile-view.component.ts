import { LanguageChoice, adoptAccountLanguage, chooseLanguage, chooseLanguageWithoutReload, languageChoice, resolveLanguage } from '@core/i18n/language';
import { Component, OnInit, ChangeDetectionStrategy } from '@angular/core';

import { Router, RouterModule } from '@angular/router';
import { finalize } from 'rxjs';
import { HttpErrorResponse } from '@angular/common/http';
import { ButtonModule } from 'primeng/button';
import { ToastModule } from 'primeng/toast';
import { ConfirmDialogModule } from 'primeng/confirmdialog';
import { DialogModule } from 'primeng/dialog';
import { PaymentService, SavedCard } from '@features/payments/payment.service';
import { MessageService, ConfirmationService } from 'primeng/api';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { User } from '@models/user.model';
import { extractErrorMessage } from '@shared/util/error-message.util';
import { getDashboardPath } from '@shared/util/dashboard-path.util';

@Component({
    selector: 'app-profile-view',
    imports: [
    RouterModule,
    ButtonModule,
    ToastModule,
    ConfirmDialogModule,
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

  deleting = false;
  loading = true;

  // Saved cards (stored at Stripe)
  cardsDialog = false;

  // Language (same choices as the app: system, Deutsch, English)
  languageDialog = false;
  readonly languageChoices: LanguageChoice[] = ['system', 'de', 'en'];
  readonly languageChoice: LanguageChoice = languageChoice();
  cardsLoading = false;
  savedCards: SavedCard[] = [];
  removingCardId: string | null = null;


  /** Google accounts sign in without a password. */
  get isGoogleAccount(): boolean {
    return this.user?.authProvider === 'GOOGLE' || this.user?.authProvider === 'APPLE';
  }

  constructor(
    private readonly authService: AuthService,
    private readonly userService: UserService,
    private readonly router: Router,
    private readonly messageService: MessageService,
    private readonly confirmationService: ConfirmationService,
    private readonly paymentService: PaymentService
  ) {
    this.user = this.authService.resolveStoredUser();
    this.displayName = this.buildDisplayName(this.user);
    this.initials = this.buildInitials(this.user);

  }

  // ----- Saved cards -----

  openSavedCards(): void {
    this.cardsDialog = true;
    this.cardsLoading = true;
    this.paymentService.getSavedCards()
      .pipe(finalize(() => this.cardsLoading = false))
      .subscribe({
        next: cards => this.savedCards = cards,
        error: (e: HttpErrorResponse) => this.showError(e, $localize`Gespeicherte Karten konnten nicht geladen werden.`)
      });
  }

  removeCard(card: SavedCard): void {
    this.confirmationService.confirm({
      header: $localize`Karte entfernen`,
      message: $localize`${this.cardLabel(card)}:cardLabel: wird aus deinem Konto entfernt. Du kannst sie bei der nächsten Zahlung wieder speichern.`,
      acceptLabel: $localize`Entfernen`,
      rejectLabel: $localize`Abbrechen`,
      accept: () => {
        this.removingCardId = card.id;
        this.paymentService.removeSavedCard(card.id)
          .pipe(finalize(() => this.removingCardId = null))
          .subscribe({
            next: () => this.savedCards = this.savedCards.filter(c => c.id !== card.id),
            error: (e: HttpErrorResponse) => this.showError(e, $localize`Karte konnte nicht entfernt werden.`)
          });
      }
    });
  }

  cardLabel(card: SavedCard): string {
    const brand = card.brand ? card.brand.charAt(0).toUpperCase() + card.brand.slice(1) : $localize`Karte`;
    return `${brand} •••• ${card.last4}`;
  }

  cardExpiry(card: SavedCard): string {
    return `${String(card.expMonth).padStart(2, '0')}/${String(card.expYear).slice(-2)}`;
  }

  private showError(e: HttpErrorResponse, fallback: string): void {
    this.messageService.add({ severity: 'error', summary: $localize`Fehler`, detail: extractErrorMessage(e, fallback) });
  }


  ngOnInit(): void {
    this.loadProfile();
  }

  goToPasswordFlow(): void {
    this.router.navigate(['/auth/email-reset'], {
      state: { returnUrl: this.router.url }
    });
  }

  openDeleteAccountDialog(): void {
    if (!this.user?.id) {
      return;
    }

    this.confirmationService.confirm({
      message: $localize`Möchtest du deinen Account wirklich löschen? Diese Aktion kann nicht rückgängig gemacht werden.`,
      header: $localize`Account löschen`,
      icon: 'pi pi-exclamation-triangle',
      acceptLabel: $localize`Ja, löschen`,
      rejectLabel: $localize`Abbrechen`,
      accept: () => this.deleteAccount()
    });
  }


  languageLabel(choice: LanguageChoice): string {
    switch (choice) {
      case 'de': return 'Deutsch';
      case 'en': return 'English';
      default: return $localize`Browsersprache`;
    }
  }

  /** Reloads the page in the chosen language (when it differs). */
  pickLanguage(choice: LanguageChoice): void {
    this.languageDialog = false;
    const previous = languageChoice();
    chooseLanguageWithoutReload(choice);
    // Stored on the account first, so the app and the emails follow; then the page reloads.
    this.userService.updateLanguage(resolveLanguage()).subscribe({
      next: () => chooseLanguage(choice),
      error: () => {
        chooseLanguageWithoutReload(previous);
        this.messageService.add({ severity: 'error', summary: $localize`Fehler`, detail: $localize`Die Sprache konnte nicht gespeichert werden.` });
      }
    });
  }

  verifyEmail(): void {
    this.router.navigateByUrl('/auth/verify-email');
  }

  /** profile/personal, profile/address, profile/notifications (in the area of the role). */
  open(page: 'personal' | 'address' | 'notifications'): void {
    this.router.navigate([getDashboardPath(this.authService.isAdmin(this.user), 'profile', page)]);
  }

  get personalSummary(): string {
    return [this.displayName, this.user?.phone].filter(Boolean).join(' · ');
  }

  get addressSummary(): string {
    const u = this.user;
    return u?.street ? `${u.street}, ${u.plz} ${u.city}` : $localize`Noch keine Adresse hinterlegt.`;
  }

  /** Signing out ends the sessions on every device (user-service revokes all of them). */
  openLogoutDialog(): void {
    this.confirmationService.confirm({
      message: $localize`Du wirst auf allen Geräten abgemeldet, auf denen du angemeldet bist.`,
      header: $localize`Abmelden`,
      icon: 'pi pi-sign-out',
      acceptLabel: $localize`Abmelden`,
      rejectLabel: $localize`Abbrechen`,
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
            summary: $localize`Account gelöscht`,
            detail: $localize`Dein Account wurde entfernt.`
          });
          this.authService.logout(false);
        },
        error: (error: HttpErrorResponse) => {
          this.messageService.add({
            severity: 'error',
            summary: $localize`Fehler`,
            detail: extractErrorMessage(error, $localize`Der Account konnte nicht gelöscht werden.`)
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
          // Changed in the app meanwhile: show the page in the account's language.
          if (adoptAccountLanguage(loadedUser.language)) {
            window.location.reload();
            return;
          }
          this.displayName = this.buildDisplayName(this.user);
          this.initials = this.buildInitials(this.user);
          this.applyUserPatch({
            email: this.user.email,
            firstName: this.user.firstName || '',
            lastName: this.user.lastName || '',
            phone: this.user.phone || '',
            street: this.user.street,
            plz: this.user.plz,
            city: this.user.city,
            country: this.user.country,
            authProvider: this.user.authProvider,
            emailVerified: this.user.emailVerified
          });
        },
        error: () => {
          this.messageService.add({
            severity: 'warn',
            summary: $localize`Profil nur lokal geladen`,
            detail: $localize`Einige Profildaten konnten nicht frisch geladen werden.`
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
      return $localize`Dein Profil`;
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

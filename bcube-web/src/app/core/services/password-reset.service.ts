import { Injectable } from '@angular/core';

const EMAIL_KEY = 'password_reset_email';

/**
 * Encapsulates the state that needs to travel across the multi-step (email → code →
 * password) reset flow, since each step is its own routed page. The e-mail address is also kept for
 * the tab (sessionStorage), so a reload on the code page does not lose it. Nothing goes into
 * localStorage: the flow only makes sense within one browser session anyway, and this
 * avoids leaking a stale email/return-url into localStorage if the flow is abandoned.
 */
@Injectable({ providedIn: 'root' })
export class PasswordResetService {
  private returnUrl: string | null = null;
  private email: string | null = null;
  private resetToken: string | null = null;
  private successMessage: string | null = null;

  setReturnUrl(url: string | undefined): void {
    this.returnUrl = url || '/login';
  }

  getReturnUrl(): string {
    return this.returnUrl || '/login';
  }

  clearReturnUrl(): void {
    this.returnUrl = null;
  }

  setEmail(email: string): void {
    this.email = email;
    sessionStorage.setItem(EMAIL_KEY, email);
  }

  getEmail(): string | null {
    return this.email ?? sessionStorage.getItem(EMAIL_KEY);
  }

  clearEmail(): void {
    this.email = null;
    sessionStorage.removeItem(EMAIL_KEY);
    this.resetToken = null;
  }

  /** Single-use token from verify-code, kept in memory only and sent with change-password. */
  setResetToken(token: string): void {
    this.resetToken = token;
  }

  getResetToken(): string | null {
    return this.resetToken;
  }

  setSuccessMessage(message: string): void {
    this.successMessage = message;
  }

  /** Reads and clears the pending success message - meant to be shown exactly once. */
  consumeSuccessMessage(): string | null {
    const message = this.successMessage;
    this.successMessage = null;
    return message;
  }
}

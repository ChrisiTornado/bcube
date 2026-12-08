import { Injectable, Optional } from '@angular/core';
import { HttpClient, HttpErrorResponse } from '@angular/common/http';
import { User } from '@models/user.model';
import { LoginRequest } from '@models/requests/user/login-request';
import { RegisterRequest } from '@models/requests/user/register-request';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { JwtResponse } from '@models/responses/user/jwt-response';
import { Observable, finalize, firstValueFrom, from, of, shareReplay, timeout } from 'rxjs';
import { Router } from '@angular/router';
import { MessageService } from 'primeng/api';
import { ResetPasswordRequest } from '@models/requests/user/reset-password-request';
import { ResetPasswordResponse } from '@models/responses/user/reset-password-response';
import { VerifyCodeResponse } from '@models/responses/user/verify-code-response';
import { ChangePasswordResponse } from '@models/responses/user/change-password-response';
import { ChangePasswordRequest } from '@models/requests/user/change-password-request';
import { isJwtExpired } from '@shared/util/jwt.util';

/** Toast after signing out (shown by the user shell). */
export const LOGOUT_MESSAGE = $localize`Erfolgreich abgemeldet.`;

@Injectable({ providedIn: 'root' })
export class AuthService {
  private readonly tokenKey = 'auth_token';
  private readonly userKey = 'auth_user';
  /**
   * Marks that a refresh token exists. The token itself is an HttpOnly cookie that scripts cannot
   * read ('cookie'); an older version stored the token itself here, which is sent once to move it
   * into the cookie.
   */
  private readonly refreshKey = 'auth_refresh';
  private refreshing$: Observable<string | null> | null = null;

  constructor(private http: HttpClient, private router: Router, @Optional() private messageService: MessageService | null) { }

  login(payload: LoginRequest): Observable<ApiResponse<JwtResponse>> {
    return this.http.post<ApiResponse<JwtResponse>>(environment.authUrl + '/login', payload);
  }

  /** Creates the account; no session yet: the code from the mail signs in (verify-email page). */
  register(payload: RegisterRequest): Observable<ApiResponse<{ email: string; codeValidMinutes: number }>> {
    return this.http.post<ApiResponse<{ email: string; codeValidMinutes: number }>>(environment.authUrl + '/register', payload);
  }

  /** After a sign-in: the backend has set the refresh token cookie. */
  storeAuth(token: string, user: User): void {
    localStorage.setItem(this.tokenKey, token);
    localStorage.setItem(this.userKey, JSON.stringify(user));
    localStorage.setItem(this.refreshKey, 'cookie');
  }

  /** [announce]: the "signed out" toast (not after deleting the account, which has its own). */
  logout(announce = true): void {
    const hadSession = this.hasRefreshToken();
    const body = this.legacyRefreshBody();
    this.clearSession();
    // Ends every session of the account on the server (all devices) and removes the cookie; best
    // effort (the local one is gone either way).
    if (hadSession) {
      this.http.post(environment.authUrl + '/logout', body).subscribe({ error: () => {} });
    }
    // The landing page is public now, so signing out just drops back to browsing as a guest; the
    // shell shows sign-in and registration again and this message.
    this.router.navigate(['/studios']).then(() => announce &&
      this.messageService?.add({ key: 'main', severity: 'success', summary: $localize`Abgemeldet`, detail: LOGOUT_MESSAGE }));
  }


  clearSession(): void {
    localStorage.removeItem(this.tokenKey);
    localStorage.removeItem(this.userKey);
    localStorage.removeItem(this.refreshKey);
  }

  hasRefreshToken(): boolean {
    return !!localStorage.getItem(this.refreshKey);
  }

  /**
   * A new access token (they last 15 minutes) via the refresh token, or null when there is none or
   * the backend ended the session (then the stored session is cleared). Errors when unreachable.
   * One renewal at a time, across tabs too: the refresh token is single-use, and the backend ends
   * every session when one is used twice.
   */
  refreshSession(staleToken: string | null): Observable<string | null> {
    if (!this.hasRefreshToken()) {
      return of(null);
    }
    if (!this.refreshing$) {
      this.refreshing$ = from(this.withRefreshLock(() => this.renew(staleToken))).pipe(
        finalize(() => (this.refreshing$ = null)),
        shareReplay(1)
      );
    }
    return this.refreshing$;
  }

  private withRefreshLock<T>(task: () => Promise<T>): Promise<T> {
    const locks = (navigator as Navigator & { locks?: LockManager }).locks;
    return locks?.request ? locks.request('bcube-auth-refresh', task) : task();
  }

  private async renew(staleToken: string | null): Promise<string | null> {
    // Another tab may have renewed while this one waited for the lock.
    const current = this.getToken();
    if (current && current !== staleToken && !isJwtExpired(current)) {
      return current;
    }
    if (!this.hasRefreshToken()) {
      return null;
    }
    try {
      // Bounded: the renewal holds a lock that every tab waits for.
      const res = await firstValueFrom(
        this.http.post<ApiResponse<JwtResponse>>(environment.authUrl + '/refresh', this.legacyRefreshBody()).pipe(timeout(15000))
      );
      const jwt = res.data;
      localStorage.setItem(this.tokenKey, jwt.token);
      localStorage.setItem(this.refreshKey, 'cookie');
      // termsAccepted turns false when the terms changed: the guards then ask for them.
      this.persistUserUpdate({
        email: jwt.email, role: jwt.role, isAdmin: jwt.role === 'ADMIN',
        termsAccepted: jwt.termsAccepted, profileComplete: jwt.profileComplete
      });
      return jwt.token;
    } catch (err) {
      if (err instanceof HttpErrorResponse && err.status === 401) {
        this.clearSession();
        return null;
      }
      throw err;
    }
  }

  resetPassword(payload: ResetPasswordRequest) {
    return this.http.post<ApiResponse<ResetPasswordResponse>>(environment.authUrl + "/reset-password", payload);
  }

  verifyCode(email: string, code: string): Observable<ApiResponse<VerifyCodeResponse>> {
    return this.http.post<ApiResponse<VerifyCodeResponse>>(environment.authUrl + '/verify-code', { email, code });
  }

  changePassword(payload: ChangePasswordRequest): Observable<ApiResponse<ChangePasswordResponse>> {
      return this.http.post<ApiResponse<ChangePasswordResponse>>(environment.authUrl + '/change-password', payload);
  }

  /** Signed in: a valid access token, or a refresh token that renews it on the next request. */
  /** The token itself only for a session stored by an older version (moved into the cookie then). */
  private legacyRefreshBody(): { refreshToken?: string } {
    const stored = localStorage.getItem(this.refreshKey);
    return stored && stored !== 'cookie' ? { refreshToken: stored } : {};
  }

  isAuthenticated(): boolean {
    const token = localStorage.getItem(this.tokenKey);
    return !!token && (!isJwtExpired(token) || this.hasRefreshToken());
  }

  getUser(): User | null {
    const raw = localStorage.getItem(this.userKey);
    return raw ? JSON.parse(raw) : null;
  }

  getRole(): string | null {
    return this.getUser()?.role ?? null;
  }

  /** Single source of truth for "is this user an admin" - derives from `role`, not a separately-tracked flag. */
  isAdmin(user?: User | null): boolean {
    return (user !== undefined ? user : this.getUser())?.role === 'ADMIN';
  }

  isUser(user?: User | null): boolean {
    return (user !== undefined ? user : this.getUser())?.role === 'USER';
  }

  getToken(): string | null {
    return localStorage.getItem(this.tokenKey);
  }

  /**
   * Resolves the current user, tolerating older/alternate field-name casings that may still be
   * present in a stored `auth_user` entry (e.g. from before the User model was normalized).
   */
  resolveStoredUser(): User | null {
    const baseUser = this.getUser();

    try {
      const raw = localStorage.getItem(this.userKey);
      const parsed = raw ? JSON.parse(raw) : null;

      if (!parsed && !baseUser) {
        return null;
      }

      return {
        ...(baseUser || {}),
        id: parsed?.id ?? baseUser?.id ?? 0,
        email: parsed?.email ?? baseUser?.email ?? '',
        role: parsed?.role ?? baseUser?.role ?? 'USER',
        firstName: parsed?.firstName ?? parsed?.firstname ?? parsed?.first_name ?? baseUser?.firstName ?? '',
        lastName: parsed?.lastName ?? parsed?.lastname ?? parsed?.last_name ?? baseUser?.lastName ?? '',
        phone: parsed?.phone ?? parsed?.phoneNumber ?? parsed?.phone_number ?? parsed?.telephone ?? baseUser?.phone ?? '',
        isAdmin: parsed?.isAdmin ?? parsed?.admin ?? baseUser?.isAdmin ?? (parsed?.role ?? baseUser?.role) === 'ADMIN'
      };
    } catch {
      return baseUser ? { ...baseUser } : null;
    }
  }

  /** Merges a partial update into the currently stored user and persists it. */
  persistUserUpdate(patch: Partial<User>): User | null {
    const current = this.resolveStoredUser();
    if (!current) {
      return null;
    }

    const updated = { ...current, ...patch };
    localStorage.setItem(this.userKey, JSON.stringify(updated));
    return updated;
  }
}
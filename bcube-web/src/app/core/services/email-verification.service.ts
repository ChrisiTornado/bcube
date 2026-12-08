import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { JwtResponse } from '@models/responses/user/jwt-response';
import { UserResponse } from '@models/responses/user/user-response';

/** The address a new account confirms (kept for the code page; no session exists yet). */
const PENDING_SIGN_UP_KEY = 'pendingSignUpEmail';

/**
 * The 6-digit code from the mail (valid 15 minutes).
 * - Sign-up: no session until the code is entered; then the server signs in (/api/auth/verify-email).
 * - New address in the profile: it counts once its code is entered; the old one stays until then.
 */
@Injectable({ providedIn: 'root' })
export class EmailVerificationService {
  constructor(private readonly http: HttpClient) {}

  static rememberSignUp(email: string): void {
    sessionStorage.setItem(PENDING_SIGN_UP_KEY, email);
  }

  static pendingSignUp(): string | null {
    return sessionStorage.getItem(PENDING_SIGN_UP_KEY);
  }

  static forgetSignUp(): void {
    sessionStorage.removeItem(PENDING_SIGN_UP_KEY);
  }

  confirmSignUp(email: string, code: string): Observable<ApiResponse<JwtResponse>> {
    return this.http.post<ApiResponse<JwtResponse>>(`${environment.authUrl}/verify-email`, { email, code });
  }

  resendSignUp(email: string): Observable<ApiResponse<void>> {
    return this.http.post<ApiResponse<void>>(`${environment.authUrl}/verify-email/resend`, { email });
  }

  confirmChange(code: string): Observable<ApiResponse<UserResponse>> {
    return this.http.post<ApiResponse<UserResponse>>(`${environment.userApiUrl}/me/email-change/confirm`, { code });
  }

  resendChange(): Observable<ApiResponse<void>> {
    return this.http.post<ApiResponse<void>>(`${environment.userApiUrl}/me/email-change/resend`, {});
  }

  cancelChange(): Observable<ApiResponse<UserResponse>> {
    return this.http.delete<ApiResponse<UserResponse>>(`${environment.userApiUrl}/me/email-change`);
  }
}

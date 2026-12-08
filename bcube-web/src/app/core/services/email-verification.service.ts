import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { UserResponse } from '@models/responses/user/user-response';

/** The code from the confirmation mail (user-service /api/users/me/email-verification). */
@Injectable({ providedIn: 'root' })
export class EmailVerificationService {
  constructor(private readonly http: HttpClient) {}

  confirm(code: string): Observable<ApiResponse<UserResponse>> {
    return this.http.post<ApiResponse<UserResponse>>(`${environment.userApiUrl}/me/email-verification/confirm`, { code });
  }

  resend(): Observable<ApiResponse<void>> {
    return this.http.post<ApiResponse<void>>(`${environment.userApiUrl}/me/email-verification`, {});
  }
}

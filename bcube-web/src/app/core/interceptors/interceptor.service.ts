import { currentLanguage } from '@core/i18n/language';
import { Injectable, Injector } from '@angular/core';
import { HttpEvent, HttpHandler, HttpInterceptor, HttpRequest, HttpErrorResponse } from '@angular/common/http';
import { Observable, catchError, switchMap, throwError } from 'rxjs';
import { Router } from '@angular/router';
import { environment } from '@environments/environment';
import { isJwtExpired } from '@shared/util/jwt.util';
import { AuthService } from '@core/services/auth.service';
import { PATTERNS } from '@shared/util/validation-patterns';

// All environment.*ApiUrl values share this origin+/api prefix (absolute in dev, relative
// same-origin in prod) - derived once so the token is only ever sent to our own backend.
const API_BASE_URL = environment.authUrl.replace(PATTERNS.trailingAuthPath, '');

/**
 * Attaches the bearer token to our own API requests only. Access tokens last 15 minutes: an
 * expired one is renewed with the refresh token before sending, and a 401 for a sent token renews
 * once and repeats the request. Only when the backend refuses the renewal is the user logged out.
 */
@Injectable({ providedIn: 'root' })
export class InterceptorService implements HttpInterceptor {
  constructor(private router: Router, private injector: Injector) {}

  /** Lazily: AuthService itself uses HttpClient (this interceptor). */
  private get auth(): AuthService {
    return this.injector.get(AuthService);
  }

  intercept(req: HttpRequest<any>, next: HttpHandler): Observable<HttpEvent<any>> {
    // The backend answers (messages, emails) in the page's language.
    if (req.url.startsWith(API_BASE_URL) || req.url.startsWith(environment.authUrl)) {
      req = req.clone({ setHeaders: { 'Accept-Language': currentLanguage() } });
    }
    // /api/auth/** is public (login/register/refresh) and must never carry a bearer token.
    const isAuthEndpoint = req.url.startsWith(environment.authUrl);
    if (isAuthEndpoint) {
      // The refresh token travels as HttpOnly cookie (set and read only with this header).
      return next.handle(req.clone({ setHeaders: { 'X-Refresh-Token-Transport': 'cookie' }, withCredentials: true }));
    }
    if (!req.url.startsWith(API_BASE_URL)) {
      return next.handle(req);
    }

    const token = localStorage.getItem('auth_token');
    if (!token) {
      return next.handle(req);
    }

    // An expired token is never sent (the services reject any invalid bearer header, even on
    // their public GETs): renew first, or go on as a guest if the session is over.
    if (isJwtExpired(token)) {
      if (!this.auth.hasRefreshToken()) {
        return next.handle(req);
      }
      return this.auth.refreshSession(token).pipe(
        switchMap((fresh) => {
          if (!fresh) {
            this.sessionEnded();
            return next.handle(req);
          }
          return this.send(req, next, fresh, true);
        })
      );
    }

    return this.send(req, next, token, false);
  }

  private send(req: HttpRequest<any>, next: HttpHandler, token: string, renewed: boolean): Observable<HttpEvent<any>> {
    return next.handle(withToken(req, token)).pipe(
      catchError((err: HttpErrorResponse) => {
        // Only a rejected *session* means "logged out" - a guest hitting a protected endpoint
        // without a token just gets the error, no forced redirect.
        if (err.status !== 401) {
          return throwError(() => err);
        }
        if (renewed) {
          this.sessionEnded();
          return throwError(() => err);
        }
        return this.auth.refreshSession(token).pipe(
          catchError(() => throwError(() => err)), // unreachable: keep the session, report the error
          switchMap((fresh) => {
            if (!fresh) {
              this.sessionEnded();
              return throwError(() => err);
            }
            return this.send(req, next, fresh, true);
          })
        );
      })
    );
  }

  private sessionEnded(): void {
    this.auth.clearSession();
    sessionStorage.setItem('sessionExpiredMessage', $localize`Bitte melde dich erneut an.`);
    this.router.navigate(['/login']);
  }
}

function withToken(req: HttpRequest<any>, token: string): HttpRequest<any> {
  return req.clone({ setHeaders: { Authorization: `Bearer ${token}` } });
}

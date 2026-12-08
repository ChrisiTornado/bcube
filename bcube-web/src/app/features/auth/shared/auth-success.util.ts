import { Router } from '@angular/router';
import { AuthService } from '@core/services/auth.service';
import { ApiResponse } from '@models/responses/api-response';
import { JwtResponse } from '@models/responses/user/jwt-response';
import { User } from '@models/user.model';
import { consumeReturnUrl } from '@shared/util/auth-return-url.util';
import { adoptAccountLanguage } from '@core/i18n/language';

/**
 * Shared "login succeeded" handling used by both login and register: persists the
 * session, hands the success message to the next page via sessionStorage, and
 * routes back to the remembered page or the role-appropriate dashboard.
 */
export function handleAuthSuccess(res: ApiResponse<JwtResponse>, auth: AuthService, router: Router): void {
  const jwt = res.data;

  const user: User = {
    id: jwt.id,
    email: jwt.email,
    role: jwt.role,
    firstName: jwt.firstName,
    lastName: jwt.lastName,
    phone: jwt.phone,
    authProvider: jwt.authProvider,
    termsAccepted: jwt.termsAccepted,
    profileComplete: jwt.profileComplete,
    emailVerified: jwt.emailVerified,
    language: jwt.language
  };

  auth.storeAuth(jwt.token, user);
  sessionStorage.setItem('loginSuccessMessage', res.message);
  // Terms not (yet) accepted or data missing: the completion step first; the guards keep sending there anyway.
  const incomplete = user.termsAccepted === false || user.profileComplete === false;
  // Then the code from the confirmation mail (e-mail sign-ups); "later" there leads on to the cubes.
  const next = incomplete ? '/auth/complete-profile' : user.emailVerified === false ? '/auth/verify-email' : getPostLoginUrl(auth, user);
  // The account speaks another language than this page: load the next page in it.
  if (adoptAccountLanguage(jwt.language)) {
    window.location.assign(next);
    return;
  }
  router.navigateByUrl(next);
}

/**
 * Where to land once signed in: always the cubes of the role (same in the app). A remembered page
 * from before the login is dropped, so it can't send a later login somewhere else.
 */
export function getPostLoginUrl(auth: AuthService, user: User): string {
  consumeReturnUrl();
  return auth.isAdmin(user) ? '/admin-dashboard/studios' : '/studios';
}

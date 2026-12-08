import { handleAuthSuccess } from './auth-success.util';
import { AuthService } from '@core/services/auth.service';
import { Router } from '@angular/router';
import { JwtResponse } from '@models/responses/user/jwt-response';

describe('handleAuthSuccess', () => {
  const auth = jasmine.createSpyObj<AuthService>('AuthService', ['storeAuth', 'isAdmin']);
  const router = jasmine.createSpyObj<Router>('Router', ['navigateByUrl']);

  function signIn(data: Partial<JwtResponse>): void {
    handleAuthSuccess({ message: 'ok', data: { token: 't', type: 'Bearer', id: 1, email: 'a@example.com', role: 'USER', termsAccepted: true, profileComplete: true, ...data } }, auth, router);
  }

  beforeEach(() => {
    router.navigateByUrl.calls.reset();
    auth.isAdmin.and.returnValue(false);
  });

  it('sends a new e-mail sign-up to the code from the confirmation mail', () => {
    signIn({ emailVerified: false });
    expect(router.navigateByUrl).toHaveBeenCalledWith('/auth/verify-email');
  });

  it('goes to the cubes once the address is confirmed', () => {
    signIn({ emailVerified: true });
    expect(router.navigateByUrl).toHaveBeenCalledWith('/studios');
  });

  it('completes the profile first', () => {
    signIn({ emailVerified: false, profileComplete: false });
    expect(router.navigateByUrl).toHaveBeenCalledWith('/auth/complete-profile');
  });
});

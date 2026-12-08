import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { MessageService } from 'primeng/api';
import { EmailVerificationService } from '@core/services/email-verification.service';
import { VerifyEmailComponent } from './verify-email.component';

describe('VerifyEmailComponent', () => {
  let http: HttpTestingController;
  let router: Router;

  function create() {
    TestBed.configureTestingModule({
      imports: [VerifyEmailComponent],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([]), MessageService]
    });
    http = TestBed.inject(HttpTestingController);
    router = TestBed.inject(Router);
    spyOn(router, 'navigateByUrl').and.resolveTo(true);
    const fixture = TestBed.createComponent(VerifyEmailComponent);
    fixture.detectChanges();
    return fixture;
  }

  /** Signed in, with a new address from the profile waiting for its code. */
  function signedInWithPendingAddress() {
    const payload = btoa(JSON.stringify({ exp: 4102444800 }));
    localStorage.setItem('auth_token', `header.${payload}.signature`);
    localStorage.setItem('auth_user', JSON.stringify({ id: 7, role: 'USER', email: 'old@example.com', pendingEmail: 'new@example.com', emailVerified: true }));
  }

  afterEach(() => {
    http.verify();
    localStorage.clear();
    sessionStorage.clear();
  });

  describe('after registering (no session)', () => {
    beforeEach(() => EmailVerificationService.rememberSignUp('new@example.com'));

    it('signs in only with the right code', () => {
      const fixture = create();
      const component = fixture.componentInstance;
      component.code = '123456';
      component.confirm();

      const req = http.expectOne(r => r.url.endsWith('/auth/verify-email'));
      expect(req.request.body).toEqual({ email: 'new@example.com', code: '123456' });
      req.flush({ message: 'ok', data: { token: 't', id: 7, email: 'new@example.com', role: 'USER', emailVerified: true, termsAccepted: true, profileComplete: true } });

      expect(localStorage.getItem('auth_token')).toBe('t');
      expect(EmailVerificationService.pendingSignUp()).toBeNull();
      expect(router.navigateByUrl).toHaveBeenCalledWith('/studios');
    });

    it('cannot be skipped: there is only the way back to the login', () => {
      const fixture = create();
      const page: HTMLElement = fixture.nativeElement;
      expect(page.textContent).not.toContain('Später');
      fixture.componentInstance.back();
      expect(localStorage.getItem('auth_token')).toBeNull();
      expect(router.navigateByUrl).toHaveBeenCalledWith('/login');
    });

    it('shows the server message for a wrong code', () => {
      const component = create().componentInstance;
      component.code = '000000';
      component.confirm();
      http.expectOne(r => r.url.endsWith('/auth/verify-email'))
        .flush({ message: 'Der eingegebene Code ist ungültig.' }, { status: 422, statusText: 'Unprocessable' });

      expect(component.error).toBe('Der eingegebene Code ist ungültig.');
      expect(component.code).toBe('');
      expect(localStorage.getItem('auth_token')).toBeNull();
    });

    it('only sends a complete code', () => {
      const component = create().componentInstance;
      component.code = '123';
      expect(component.complete).toBeFalse();
      component.confirm();
      http.expectNone(r => r.url.endsWith('/auth/verify-email'));
    });
  });

  it('without a pending sign-up it goes to the login', () => {
    create();
    expect(router.navigateByUrl).toHaveBeenCalledWith('/login');
  });

  it('a new address from the profile counts once its code is entered', () => {
    signedInWithPendingAddress();
    const component = create().componentInstance;
    expect(component.email).toBe('new@example.com');
    component.code = '123456';
    component.confirm();

    http.expectOne(r => r.url.endsWith('/me/email-change/confirm'))
      .flush({ message: 'ok', data: { email: 'new@example.com', pendingEmail: null, emailVerified: true } });

    const stored = JSON.parse(localStorage.getItem('auth_user')!);
    expect(stored.email).toBe('new@example.com');
    expect(stored.pendingEmail).toBeNull();
    expect(router.navigateByUrl).toHaveBeenCalledWith('/profile');
  });
});

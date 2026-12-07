import { TestBed } from '@angular/core/testing';
import { HttpClient, provideHttpClient, withInterceptorsFromDi, HTTP_INTERCEPTORS, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { environment } from '@environments/environment';
import { InterceptorService } from './interceptor.service';

describe('InterceptorService', () => {
  let http: HttpClient;
  let httpMock: HttpTestingController;
  let router: Router;

  const ownApiUrl = `${environment.authUrl.replace(/\/auth$/, '')}/whatever`;
  const externalUrl = 'https://api.mapbox.com/whatever';

  function fakeJwt(expiresInSeconds: number): string {
    const base64url = (obj: unknown) => btoa(JSON.stringify(obj)).replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
    return `${base64url({ alg: 'HS256' })}.${base64url({ exp: Math.floor(Date.now() / 1000) + expiresInSeconds })}.fake-signature`;
  }

  const validToken = fakeJwt(3600);

  beforeEach(() => {
    localStorage.clear();

    TestBed.configureTestingModule({
      providers: [
        provideHttpClient(withXhr(), withInterceptorsFromDi()),
        provideHttpClientTesting(),
        provideRouter([]),
        { provide: HTTP_INTERCEPTORS, useClass: InterceptorService, multi: true }
      ]
    });

    http = TestBed.inject(HttpClient);
    httpMock = TestBed.inject(HttpTestingController);
    router = TestBed.inject(Router);
  });

  afterEach(() => {
    httpMock.verify();
    localStorage.clear();
    sessionStorage.clear();
  });

  it('attaches the bearer token to our own API requests when a token is stored', () => {
    localStorage.setItem('auth_token', validToken);

    http.get(ownApiUrl).subscribe();

    const req = httpMock.expectOne(ownApiUrl);
    expect(req.request.headers.get('Authorization')).toBe(`Bearer ${validToken}`);
    req.flush({});
  });

  it('does not attach an Authorization header when no token is stored', () => {
    http.get(ownApiUrl).subscribe();

    const req = httpMock.expectOne(ownApiUrl);
    expect(req.request.headers.has('Authorization')).toBeFalse();
    req.flush({});
  });

  it('does not attach an expired token', () => {
    localStorage.setItem('auth_token', fakeJwt(-10));

    http.get(ownApiUrl).subscribe();

    const req = httpMock.expectOne(ownApiUrl);
    expect(req.request.headers.has('Authorization')).toBeFalse();
    req.flush({});
  });

  it('does not redirect a guest (no token sent) on a 401 response', () => {
    const navigateSpy = spyOn(router, 'navigate');

    http.get(ownApiUrl).subscribe({ error: () => {} });

    const req = httpMock.expectOne(ownApiUrl);
    req.flush({}, { status: 401, statusText: 'Unauthorized' });

    expect(navigateSpy).not.toHaveBeenCalled();
    expect(sessionStorage.getItem('sessionExpiredMessage')).toBeNull();
  });

  it('does not attach the bearer token to requests outside our own API, even with a token stored', () => {
    localStorage.setItem('auth_token', validToken);

    http.get(externalUrl).subscribe();

    const req = httpMock.expectOne(externalUrl);
    expect(req.request.headers.has('Authorization')).toBeFalse();
    req.flush({});
  });

  it('clears stored auth and redirects to /login on a 401 response', () => {
    localStorage.setItem('auth_token', validToken);
    localStorage.setItem('auth_user', JSON.stringify({ id: 1 }));
    const navigateSpy = spyOn(router, 'navigate');

    http.get(ownApiUrl).subscribe({ error: () => {} });

    const req = httpMock.expectOne(ownApiUrl);
    req.flush({ message: 'Unauthorized' }, { status: 401, statusText: 'Unauthorized' });

    expect(localStorage.getItem('auth_token')).toBeNull();
    expect(localStorage.getItem('auth_user')).toBeNull();
    expect(navigateSpy).toHaveBeenCalledWith(['/login']);
    expect(sessionStorage.getItem('sessionExpiredMessage')).toBeTruthy();
  });

  it('leaves stored auth untouched and does not redirect on a non-401 error', () => {
    localStorage.setItem('auth_token', validToken);
    localStorage.setItem('auth_user', JSON.stringify({ id: 1 }));
    const navigateSpy = spyOn(router, 'navigate');

    http.get(ownApiUrl).subscribe({ error: () => {} });

    const req = httpMock.expectOne(ownApiUrl);
    req.flush({ message: 'Server error' }, { status: 500, statusText: 'Internal Server Error' });

    expect(localStorage.getItem('auth_token')).toBe(validToken);
    expect(localStorage.getItem('auth_user')).not.toBeNull();
    expect(navigateSpy).not.toHaveBeenCalled();
  });

  it('propagates the error to the caller after handling a 401', () => {
    localStorage.setItem('auth_token', validToken);
    let caughtStatus: number | undefined;

    http.get(ownApiUrl).subscribe({
      error: (err) => (caughtStatus = err.status)
    });

    const req = httpMock.expectOne(ownApiUrl);
    req.flush({}, { status: 401, statusText: 'Unauthorized' });

    expect(caughtStatus).toBe(401);
  });

  describe('with a refresh token', () => {
    const refreshUrl = `${environment.authUrl}/refresh`;
    const flushRefresh = async (answer: { token: string; refreshToken: string } | null) => {
      // The renewal runs behind a Web Lock (a promise): wait until it reaches the HTTP call.
      let pending = httpMock.match(refreshUrl);
      for (let i = 0; i < 100 && pending.length === 0; i++) {
        await new Promise((resolve) => setTimeout(resolve, 5));
        pending = httpMock.match(refreshUrl);
      }
      expect(pending.length).toBe(1);
      const req = pending[0];
      expect(req.request.body).toEqual({});
      expect(req.request.headers.get('X-Refresh-Token-Transport')).toBe('cookie');
      if (answer) {
        req.flush({ message: 'ok', data: { token: answer.token, id: 1, email: 'a@b.at', role: 'USER' } });
      } else {
        req.flush({ message: 'Sitzung abgelaufen' }, { status: 401, statusText: 'Unauthorized' });
      }
      await new Promise((resolve) => setTimeout(resolve, 0));
    };

    beforeEach(() => {
      // Without Web Locks: the lock is shared by every test in this browser, and one left waiting
      // would block the next. (Tabs taking turns is the browser's job.)
      spyOnProperty(navigator, 'locks').and.returnValue(undefined as unknown as LockManager);
      localStorage.setItem('auth_user', JSON.stringify({ id: 1, role: 'USER' }));
      localStorage.setItem('auth_refresh', 'cookie');
    });

    it('renews an expired token before sending', async () => {
      localStorage.setItem('auth_token', fakeJwt(-10));
      const fresh = fakeJwt(900);

      http.get(ownApiUrl).subscribe();
      await flushRefresh({ token: fresh, refreshToken: 'r2' });

      const req = httpMock.expectOne(ownApiUrl);
      expect(req.request.headers.get('Authorization')).toBe(`Bearer ${fresh}`);
      req.flush({});
      expect(localStorage.getItem('auth_token')).toBe(fresh);
      expect(localStorage.getItem('auth_refresh')).toBe('cookie');
    });

    it('renews once on a 401 and repeats the request', async () => {
      localStorage.setItem('auth_token', validToken);
      const fresh = fakeJwt(900);
      let body: unknown;

      http.get(ownApiUrl).subscribe((res) => (body = res));
      httpMock.expectOne(ownApiUrl).flush({}, { status: 401, statusText: 'Unauthorized' });
      await flushRefresh({ token: fresh, refreshToken: 'r2' });

      const retry = httpMock.expectOne(ownApiUrl);
      expect(retry.request.headers.get('Authorization')).toBe(`Bearer ${fresh}`);
      retry.flush({ ok: true });
      expect(body).toEqual({ ok: true });
    });

    it('logs out when the backend refuses the renewal', async () => {
      localStorage.setItem('auth_token', fakeJwt(-10));
      const navigateSpy = spyOn(router, 'navigate');

      http.get(ownApiUrl).subscribe({ error: () => {} });
      await flushRefresh(null);

      httpMock.expectOne(ownApiUrl).flush({});
      expect(localStorage.getItem('auth_token')).toBeNull();
      expect(localStorage.getItem('auth_refresh')).toBeNull();
      expect(navigateSpy).toHaveBeenCalledWith(['/login']);
    });

    it('moves a token stored by an older version into the cookie', async () => {
      localStorage.setItem('auth_refresh', 'r-old');
      localStorage.setItem('auth_token', fakeJwt(-10));

      http.get(ownApiUrl).subscribe();
      let pending = httpMock.match(refreshUrl);
      for (let i = 0; i < 100 && pending.length === 0; i++) {
        await new Promise((resolve) => setTimeout(resolve, 5));
        pending = httpMock.match(refreshUrl);
      }
      expect(pending[0].request.body).toEqual({ refreshToken: 'r-old' });
      pending[0].flush({ message: 'ok', data: { token: fakeJwt(900), id: 1, email: 'a@b.at', role: 'USER' } });
      await new Promise((resolve) => setTimeout(resolve, 0));
      httpMock.expectOne(ownApiUrl).flush({});
      expect(localStorage.getItem('auth_refresh')).toBe('cookie');
    });
  });
});

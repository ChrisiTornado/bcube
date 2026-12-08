import { TestBed } from '@angular/core/testing';
import { provideHttpClient } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { Router, provideRouter } from '@angular/router';
import { MessageService } from 'primeng/api';
import { VerifyEmailComponent } from './verify-email.component';

describe('VerifyEmailComponent', () => {
  let http: HttpTestingController;
  let router: Router;

  function create() {
    const payload = btoa(JSON.stringify({ exp: 4102444800 }));
    localStorage.setItem('auth_token', `header.${payload}.signature`);
    localStorage.setItem('auth_user', JSON.stringify({ id: 7, role: 'USER', email: 'new@example.com', emailVerified: false }));
    TestBed.configureTestingModule({
      imports: [VerifyEmailComponent],
      providers: [provideHttpClient(), provideHttpClientTesting(), provideRouter([]), MessageService]
    });
    http = TestBed.inject(HttpTestingController);
    router = TestBed.inject(Router);
    spyOn(router, 'navigateByUrl').and.resolveTo(true);
    const fixture = TestBed.createComponent(VerifyEmailComponent);
    fixture.detectChanges();
    return fixture.componentInstance;
  }

  afterEach(() => {
    http.verify();
    localStorage.clear();
  });

  it('confirms the code and marks the address as confirmed', () => {
    const component = create();
    component.code = '123456';
    component.confirm();

    const req = http.expectOne(r => r.url.endsWith('/me/email-verification/confirm'));
    expect(req.request.body).toEqual({ code: '123456' });
    req.flush({ message: 'ok', data: { emailVerified: true } });

    expect(JSON.parse(localStorage.getItem('auth_user')!).emailVerified).toBeTrue();
    expect(router.navigateByUrl).toHaveBeenCalledWith('/studios');
  });

  it('shows the server message for a wrong code', () => {
    const component = create();
    component.code = '000000';
    component.confirm();
    http.expectOne(r => r.url.endsWith('/confirm'))
      .flush({ message: 'Der eingegebene Code ist ungültig.' }, { status: 422, statusText: 'Unprocessable' });

    expect(component.error).toBe('Der eingegebene Code ist ungültig.');
    expect(component.code).toBe('');
  });

  it('only sends a complete code', () => {
    const component = create();
    component.code = '123';
    expect(component.complete).toBeFalse();
    component.confirm();
    http.expectNone(r => r.url.endsWith('/confirm'));
  });
});

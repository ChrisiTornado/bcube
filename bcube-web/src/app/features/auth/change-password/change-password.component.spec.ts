import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { ConfirmationService } from 'primeng/api';
import { HttpTestingController } from '@angular/common/http/testing';
import { environment } from '@environments/environment';
import { AuthService } from '@core/services/auth.service';
import { PasswordResetService } from '@core/services/password-reset.service';

import { ChangePasswordComponent } from '@features/auth/change-password/change-password.component';

describe('ChangePasswordComponent', () => {
  let component: ChangePasswordComponent;
  let fixture: ComponentFixture<ChangePasswordComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [ChangePasswordComponent],
      providers: [provideHttpClient(withXhr()), provideHttpClientTesting(), provideRouter([]), ConfirmationService]
    })
    .compileComponents();
    
    fixture = TestBed.createComponent(ChangePasswordComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('signed in: signs in again with the new password (the change ended every session)', () => {
    const auth = TestBed.inject(AuthService);
    const http = TestBed.inject(HttpTestingController);
    spyOn(auth, 'isAuthenticated').and.returnValue(true);
    spyOn(auth, 'resolveStoredUser').and.returnValue({ id: 1, email: 'max@bcube.at', role: 'USER' });
    const store = spyOn(auth, 'storeAuth');
    component.email = 'max@bcube.at';
    component.formGroup.setValue({ password: 'neu-und-lang', confirmPassword: 'neu-und-lang' });

    component.submit();
    http.expectOne(`${environment.authUrl}/change-password`).flush({ message: 'Neues Passwort gespeichert', data: { success: true } });
    const login = http.expectOne(`${environment.authUrl}/login`);
    expect(login.request.body).toEqual({ email: 'max@bcube.at', password: 'neu-und-lang' });
    login.flush({ message: 'ok', data: { token: 't2', refreshToken: 'r2', type: 'Bearer', id: 1, email: 'max@bcube.at', role: 'USER' } });

    expect(store).toHaveBeenCalledWith('t2', jasmine.objectContaining({ id: 1 }), 'r2');
  });
});

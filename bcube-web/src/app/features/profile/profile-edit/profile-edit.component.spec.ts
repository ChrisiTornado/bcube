import { ComponentFixture, TestBed } from '@angular/core/testing';
import { HttpErrorResponse } from '@angular/common/http';
import { ActivatedRoute, Router } from '@angular/router';
import { MessageService } from 'primeng/api';
import { of, throwError } from 'rxjs';
import { ProfileEditComponent, ProfileSection } from './profile-edit.component';
import { AuthService } from '@core/services/auth.service';
import { UserService } from '@features/users/user.service';
import { User } from '@models/user.model';

describe('ProfileEditComponent', () => {
  let component: ProfileEditComponent;
  let fixture: ComponentFixture<ProfileEditComponent>;
  let authService: jasmine.SpyObj<AuthService>;
  let userService: jasmine.SpyObj<UserService>;
  let router: jasmine.SpyObj<Router>;
  let messageService: MessageService;

  const storedUser: User = {
    id: 1, firstName: 'Test', lastName: 'User', email: 'test@example.com', phone: '+43123', role: 'USER',
    street: 'Hauptstraße 1', plz: '1100', city: 'Wien', country: 'Österreich'
  };

  function setup(section: ProfileSection, user: User = storedUser): void {
    authService = jasmine.createSpyObj('AuthService', ['resolveStoredUser', 'isAdmin', 'persistUserUpdate']);
    authService.resolveStoredUser.and.returnValue(user);
    authService.isAdmin.and.returnValue(false);
    userService = jasmine.createSpyObj('UserService', ['getById', 'updateUser']);
    userService.getById.and.returnValue(of(user));
    router = jasmine.createSpyObj('Router', ['navigate']);
    messageService = new MessageService();

    TestBed.configureTestingModule({
      imports: [ProfileEditComponent],
      providers: [
        { provide: AuthService, useValue: authService },
        { provide: UserService, useValue: userService },
        { provide: Router, useValue: router },
        { provide: MessageService, useValue: messageService },
        { provide: ActivatedRoute, useValue: { snapshot: { data: { section } } } }
      ]
    });
    fixture = TestBed.createComponent(ProfileEditComponent);
    component = fixture.componentInstance;
    fixture.detectChanges();
  }

  it('personal data: only name, email and phone, filled from the server', () => {
    setup('personal');
    expect(component.title).toBe('Persönliche Daten');
    expect(fixture.nativeElement.querySelector('#pe-email').value).toBe('test@example.com');
    expect(fixture.nativeElement.querySelector('#pe-street')).toBeNull();
  });

  it('address: a missing street is marked below the field, nothing is sent', () => {
    setup('address');
    component.form.patchValue({ street: '' });
    component.save();
    fixture.detectChanges();

    expect(userService.updateUser).not.toHaveBeenCalled();
    expect(fixture.nativeElement.querySelector('#pe-street').classList).toContain('auth-invalid');
    expect(fixture.nativeElement.textContent).toContain('Straße und Hausnummer sind erforderlich');
    expect(fixture.nativeElement.querySelector('#pe-firstName')).toBeNull();
  });

  it('saving one part sends the other unchanged, stores it and goes back', () => {
    setup('address');
    userService.updateUser.and.returnValue(of({ message: 'ok', data: storedUser } as any));
    const addSpy = spyOn(messageService, 'add');
    component.form.patchValue({ street: 'Neugasse 9' });

    component.save();

    expect(userService.updateUser).toHaveBeenCalledWith(jasmine.objectContaining({
      id: 1, firstName: 'Test', email: 'test@example.com', phone: '+43123', street: 'Neugasse 9', plz: '1100'
    }));
    expect(authService.persistUserUpdate).toHaveBeenCalledWith(jasmine.objectContaining({ street: 'Neugasse 9' }));
    expect(addSpy).toHaveBeenCalledWith(jasmine.objectContaining({ severity: 'success' }));
    expect(router.navigate).toHaveBeenCalledWith(['/profile']);
  });

  it('an invalid personal field blocks saving even when the address is fine', () => {
    setup('personal');
    component.form.patchValue({ email: 'kein-mail' });
    component.save();
    expect(userService.updateUser).not.toHaveBeenCalled();
  });

  it('shows the backend error and stays', () => {
    setup('personal');
    userService.updateUser.and.returnValue(throwError(() => new HttpErrorResponse({ status: 500 })));
    const addSpy = spyOn(messageService, 'add');

    component.save();

    expect(addSpy).toHaveBeenCalledWith(jasmine.objectContaining({ severity: 'error' }));
    expect(router.navigate).not.toHaveBeenCalled();
    expect(component.saving).toBeFalse();
  });

  it('Google accounts: name and email read-only', () => {
    setup('personal', { ...storedUser, authProvider: 'GOOGLE' });
    expect(fixture.nativeElement.querySelector('#pe-email').readOnly).toBeTrue();
    expect(fixture.nativeElement.querySelector('#pe-phone').readOnly).toBeFalse();
  });
});

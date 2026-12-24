import { TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { MessageService } from 'primeng/api';
import { environment } from '@environments/environment';
import { LocksViewComponent } from './locks-view.component';

describe('LocksViewComponent', () => {
  let http: HttpTestingController;
  let messages: jasmine.SpyObj<MessageService>;

  const lock = {
    smartlockId: 5, name: 'Cube Neubau', known: true, state: 'Verriegelt', online: true, batteryCritical: false,
    batteryCharge: 80, doorOpen: false, activeCodes: 1, pendingRemovals: 0, failedRemovals: 0, cubes: []
  };

  function render() {
    messages = jasmine.createSpyObj('MessageService', ['add']);
    TestBed.configureTestingModule({
      imports: [LocksViewComponent],
      providers: [provideHttpClient(withXhr()), provideHttpClientTesting(), provideRouter([]), { provide: MessageService, useValue: messages }]
    });
    http = TestBed.inject(HttpTestingController);
    const fixture = TestBed.createComponent(LocksViewComponent);
    fixture.detectChanges();
    http.expectOne(environment.adminStudioApiUrl + '/locks').flush({ message: 'ok', data: { mock: false, nukiReachable: true, locks: [lock], freeCubes: [{ id: 2, name: 'Cube Frei', active: true }] } });
    fixture.detectChanges();
    return fixture;
  }

  afterEach(() => http.verify());

  it('opens a door only with a reason, and says so', () => {
    const fixture = render();
    const page: HTMLElement = fixture.nativeElement;

    (page.querySelector('.lock-open-button') as HTMLButtonElement).click();
    fixture.detectChanges();
    const submit = page.querySelector('.lock-open-form button[type=submit]') as HTMLButtonElement;
    expect(submit.disabled).withContext('no reason yet').toBeTrue();

    fixture.componentInstance.openReason = 'Code geht nicht, Buchung #42';
    fixture.componentInstance.confirmOpening(fixture.componentInstance.overview!.locks[0]);
    const request = http.expectOne(environment.adminStudioApiUrl + '/locks/5/open');
    expect(request.request.method).toBe('POST');
    expect(request.request.body).toEqual({ reason: 'Code geht nicht, Buchung #42' });
    request.flush({ message: 'Tür geöffnet', data: { mock: false } });

    expect(messages.add).toHaveBeenCalledWith(jasmine.objectContaining({ severity: 'success', detail: 'Tür geöffnet' }));
    expect(fixture.componentInstance.openingLock).toBeNull();
  });

  it('shows the error when the lock cannot be reached', () => {
    const fixture = render();
    fixture.componentInstance.openReason = 'Test';
    fixture.componentInstance.confirmOpening(fixture.componentInstance.overview!.locks[0]);
    http.expectOne(environment.adminStudioApiUrl + '/locks/5/open')
      .flush({ message: 'Die Tür konnte nicht geöffnet werden. Ist das Schloss online?' }, { status: 502, statusText: 'Bad Gateway' });

    expect(messages.add).toHaveBeenCalledWith(jasmine.objectContaining({ severity: 'error' }));
  });

  it('adds a lock in the popup only with a number and a cube, then reloads', () => {
    const component = render().componentInstance;
    component.openAdd();
    component.lockForm.setValue({ smartlockId: 'abc', studioId: null });
    component.saveLock();
    expect(component.submitted && component.lockForm.invalid).toBeTrue();

    component.lockForm.setValue({ smartlockId: '17000000009', studioId: 2 });
    component.saveLock();
    const request = http.expectOne(environment.adminStudioApiUrl + '/locks');
    expect(request.request.body).toEqual({ smartlockId: 17000000009, studioId: 2 });
    request.flush({ message: 'Schloss hinzugefügt', data: null });
    expect(component.dialogVisible).toBeFalse();
    http.expectOne(environment.adminStudioApiUrl + '/locks')
      .flush({ message: 'ok', data: { mock: false, nukiReachable: true, locks: [], freeCubes: [] } });
  });

  it('edits a lock and can take it off its cube', () => {
    const component = render().componentInstance;
    component.openEdit({ ...lock, cubes: [{ id: 1, name: 'Cube Neubau', active: true }] });
    expect(component.lockForm.value).toEqual({ smartlockId: '5', studioId: 1 });

    component.lockForm.setValue({ smartlockId: '6', studioId: 1 });
    component.saveLock();
    const request = http.expectOne(environment.adminStudioApiUrl + '/locks/5');
    expect(request.request.method).toBe('PUT');
    expect(request.request.body).toEqual({ smartlockId: 6, studioId: 1 });
    request.flush({ message: 'Schloss gespeichert', data: null });
    http.expectOne(environment.adminStudioApiUrl + '/locks')
      .flush({ message: 'ok', data: { mock: false, nukiReachable: true, locks: [], freeCubes: [] } });
  });

  it('offers deleting only for a lock that is on no cube', () => {
    const fixture = render();
    const component = fixture.componentInstance;
    const page: HTMLElement = fixture.nativeElement;
    const card = () => page.querySelector('.lock-card')!.textContent;

    component.overview!.locks = [{ ...lock, spare: false, cubes: [{ id: 1, name: 'Cube Neubau', active: true }] }];
    fixture.detectChanges();
    expect(card()).not.toContain('Schloss löschen');
    expect(page.querySelector('.lock-edit')).not.toBeNull();

    component.overview!.locks = [{ ...lock, spare: true }];
    fixture.detectChanges();
    expect(card()).toContain('Schloss löschen');

    component.deleteLock(component.overview!.locks[0]);
    const request = http.expectOne(environment.adminStudioApiUrl + '/locks/5');
    expect(request.request.method).toBe('DELETE');
    request.flush({ message: 'Schloss gelöscht', data: null });
    http.expectOne(environment.adminStudioApiUrl + '/locks')
      .flush({ message: 'ok', data: { mock: false, nukiReachable: true, locks: [], freeCubes: [] } });
  });
});

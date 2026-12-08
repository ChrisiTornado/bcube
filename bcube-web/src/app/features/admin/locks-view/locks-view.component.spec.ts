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
    http.expectOne(environment.adminStudioApiUrl + '/locks').flush({ message: 'ok', data: { mock: false, nukiReachable: true, locks: [lock] } });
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
});

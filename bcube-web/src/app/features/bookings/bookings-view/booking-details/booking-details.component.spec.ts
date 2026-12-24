import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideNoopAnimations } from '@angular/platform-browser/animations';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { MessageService, ConfirmationService } from 'primeng/api';
import { environment } from '@environments/environment';
import { AuthService } from '@core/services/auth.service';
import { provideTestRules } from '@core/services/rules.service.testing';
import { BookingStatus } from '@models/booking-status.model';
import { BookingDetailsResponse } from '@models/responses/booking/booking-details-response';

import { BookingDetailsComponent } from '@features/bookings/bookings-view/booking-details/booking-details.component';

describe('BookingDetailsComponent', () => {
  let component: BookingDetailsComponent;
  let fixture: ComponentFixture<BookingDetailsComponent>;
  let http: HttpTestingController;

  const minutesFromNow = (minutes: number) => new Date(Date.now() + minutes * 60_000).toISOString();
  const booking = (over: Partial<BookingDetailsResponse> = {}): BookingDetailsResponse => ({
    id: 7,
    user: { id: 1, firstName: 'Max', lastName: 'Muster', email: 'max@bcube.at' } as BookingDetailsResponse['user'],
    studio: null,
    date: '2026-12-10',
    startTime: minutesFromNow(10),
    endTime: minutesFromNow(130),
    status: BookingStatus.CONFIRMED,
    createdAt: minutesFromNow(-1000),
    accessCode: null,
    clientSecret: null,
    amountDueCents: null,
    checkedInAt: null,
    checkedOutAt: null,
    checkInOpensAt: null,
    ...over
  });

  function setUp(isUser: boolean): void {
    TestBed.configureTestingModule({
      imports: [BookingDetailsComponent],
      providers: [
        provideHttpClient(withXhr()),
        provideHttpClientTesting(),
        provideRouter([]),
        provideNoopAnimations(),
        provideTestRules(),
        MessageService,
        ConfirmationService,
        { provide: AuthService, useValue: { isUser: () => isUser } },
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap({ id: '7' }) } } }
      ]
    });
    fixture = TestBed.createComponent(BookingDetailsComponent);
    component = fixture.componentInstance;
    http = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  }

  function respond(details: BookingDetailsResponse): void {
    http.expectOne(`${environment.bookingApiUrl}/7`).flush({ message: '', data: details });
    http.match(() => true).forEach(request => request.flush(null, { status: 404, statusText: 'Not Found' }));
    fixture.detectChanges();
  }

  const text = () => (fixture.nativeElement as HTMLElement).textContent ?? '';

  it('customer, code entered at the door: button to check in; check-in shows the code and hides storno', () => {
    setUp(true);
    respond(booking({ doorEntryAt: minutesFromNow(0) }));
    expect(component.visit).toBe('checkIn');
    expect(text()).toContain('ob im Cube alles in Ordnung ist');
    expect(component.canStorno).toBeTrue();

    component.openReport(false);
    component.sendReport({ condition: 'OK' });
    const request = http.expectOne(`${environment.bookingApiUrl}/7/check-in`);
    expect(request.request.body).toEqual({ condition: 'OK' });
    request.flush({ message: 'Eingecheckt. Viel Spaß im Cube!', data: booking({ checkedInAt: minutesFromNow(0), accessCode: '482913', accessCodeValidFrom: '2026-12-10T11:00:00Z', accessCodeValidUntil: '2026-12-10T14:00:00Z' }) });
    fixture.detectChanges();

    expect(text()).toContain('482913');
    expect(text()).toMatch(/Gültig von 10\.12\.2026, \d\d:00 bis 10\.12\.2026, \d\d:00/);
    expect(component.visit).toBe('inSession');
    expect(component.canStorno).toBeFalse();
    expect(component.reportVisible).toBeFalse();
  });

  it('customer, before the window: says when the check-in opens', () => {
    setUp(true);
    respond(booking({ startTime: minutesFromNow(120), endTime: minutesFromNow(240) }));
    expect(component.visit).toBe('upcoming');
    expect(text()).toContain('Einchecken ab');
  });

  it('admins see no check-in', () => {
    setUp(false);
    respond(booking());
    expect(component.visit).toBe('none');
  });

  it('check-out sends to /check-out', () => {
    setUp(true);
    respond(booking({ checkedInAt: minutesFromNow(-5), accessCode: '482913' }));
    component.openReport(true);
    component.sendReport({ condition: 'ISSUE', description: 'Licht', images: [] });
    http.expectOne(`${environment.bookingApiUrl}/7/check-out`)
      .flush({ message: 'Ausgecheckt.', data: booking({ checkedInAt: minutesFromNow(-5), checkedOutAt: minutesFromNow(0), status: BookingStatus.DONE }) });
    fixture.detectChanges();
    expect(component.visit).toBe('finished');
    expect(text()).toContain('Ausgecheckt');
  });
});

import { TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { environment } from '@environments/environment';
import { RulesService } from './rules.service';
import { TEST_BOOKING_RULES, TEST_STUDIO_RULES } from './rules.service.testing';

describe('RulesService', () => {
  let service: RulesService;
  let httpMock: HttpTestingController;

  beforeEach(() => {
    TestBed.configureTestingModule({
      providers: [provideHttpClient(withXhr()), provideHttpClientTesting()]
    });
    service = TestBed.inject(RulesService);
    httpMock = TestBed.inject(HttpTestingController);
  });

  afterEach(() => httpMock.verify());

  it('loads both rule sets from the backend', () => {
    service.load().subscribe();
    httpMock.expectOne(environment.bookingApiUrl + '/rules').flush({ message: 'ok', data: TEST_BOOKING_RULES });
    httpMock.expectOne(environment.studioApiUrl + '/rules').flush({ message: 'ok', data: TEST_STUDIO_RULES });

    expect(service.booking).toEqual(TEST_BOOKING_RULES);
    expect(service.studio).toEqual(TEST_STUDIO_RULES);
  });

  it('keeps null when a rule set cannot be loaded (the app still starts)', () => {
    let done = false;
    service.load().subscribe(() => done = true);
    httpMock.expectOne(environment.bookingApiUrl + '/rules').flush('down', { status: 503, statusText: 'Unavailable' });
    httpMock.expectOne(environment.studioApiUrl + '/rules').flush({ message: 'ok', data: TEST_STUDIO_RULES });

    expect(done).toBeTrue();
    expect(service.booking).toBeNull();
    expect(service.refundPercent(new Date())).toBeNull();
    expect(service.lastBookableDay()).toBeNull();
  });

  it('refund and horizon follow the rules', () => {
    service.booking = TEST_BOOKING_RULES;
    const now = new Date(2026, 0, 31, 9, 0);

    expect(service.refundPercent(new Date(2026, 1, 1, 9, 0), now)).toBe(100);
    expect(service.refundPercent(new Date(2026, 1, 1, 8, 59), now)).toBe(50);
    // Same day 12 months later, clamped to the end of a shorter month.
    expect(service.lastBookableDay(now)).toEqual(new Date(2027, 0, 31));
    expect(service.lastBookableDay(new Date(2026, 2, 31))).toEqual(new Date(2027, 2, 31));
    service.booking = { ...TEST_BOOKING_RULES, bookingHorizonMonths: 1 };
    expect(service.lastBookableDay(now)).toEqual(new Date(2026, 1, 28));
  });
});

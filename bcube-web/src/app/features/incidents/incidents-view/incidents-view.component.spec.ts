import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { provideRouter } from '@angular/router';
import { environment } from '@environments/environment';
import { IncidentResponse } from '@models/responses/incident/incident-response';
import { IncidentsViewComponent } from '@features/incidents/incidents-view/incidents-view.component';

export const TEST_INCIDENT: IncidentResponse = {
  id: 5, bookingId: 77, studioId: 1, studioName: 'bcube Hauptbahnhof', userId: 3, customerName: 'Eva Zett',
  customerEmail: 'eva@bcube.at', customerPhone: null, phase: 'CHECK_IN', description: 'Lampe kaputt', status: 'OPEN',
  adminNote: null, createdAt: '2026-12-07T10:50:00Z', resolvedAt: null, bookingStart: '2026-12-07T11:00:00Z',
  bookingEnd: '2026-12-07T13:00:00Z', imageCount: 1, images: null, previousBooking: null
};

describe('IncidentsViewComponent', () => {
  let fixture: ComponentFixture<IncidentsViewComponent>;
  let http: HttpTestingController;
  const url = `${environment.bookingApiUrl}/incidents`;
  const page = (content: IncidentResponse[]) => ({ message: '', data: { content, totalPages: 1, totalElements: content.length, number: 0, size: 20, last: true } });

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [IncidentsViewComponent],
      providers: [provideHttpClient(withXhr()), provideHttpClientTesting(), provideRouter([])]
    });
    fixture = TestBed.createComponent(IncidentsViewComponent);
    http = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
  });

  it('loads open incidents first; "Alle" drops the filter', () => {
    const open = http.expectOne(request => request.url === url);
    expect(open.request.params.get('status')).toBe('OPEN');
    open.flush(page([TEST_INCIDENT]));
    fixture.detectChanges();
    const text = (fixture.nativeElement as HTMLElement).textContent!;
    expect(text).toContain('bcube Hauptbahnhof');
    expect(text).toContain('Lampe kaputt');
    expect(text).toContain('1 Foto');

    fixture.componentInstance.select(null);
    const all = http.expectOne(request => request.url === url);
    expect(all.request.params.has('status')).toBeFalse();
    all.flush(page([]));
    fixture.detectChanges();
    expect((fixture.nativeElement as HTMLElement).textContent).toContain('Keine Meldungen.');
  });
});

import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { ActivatedRoute, convertToParamMap, provideRouter } from '@angular/router';
import { MessageService } from 'primeng/api';
import { environment } from '@environments/environment';
import { IncidentDetailsComponent } from '@features/incidents/incident-details/incident-details.component';
import { TEST_INCIDENT } from '@features/incidents/incidents-view/incidents-view.component.spec';

describe('IncidentDetailsComponent', () => {
  let fixture: ComponentFixture<IncidentDetailsComponent>;
  let http: HttpTestingController;
  const url = `${environment.bookingApiUrl}/incidents/5`;

  beforeEach(() => {
    TestBed.configureTestingModule({
      imports: [IncidentDetailsComponent],
      providers: [
        provideHttpClient(withXhr()),
        provideHttpClientTesting(),
        provideRouter([]),
        MessageService,
        { provide: ActivatedRoute, useValue: { snapshot: { paramMap: convertToParamMap({ id: '5' }) } } }
      ]
    });
    fixture = TestBed.createComponent(IncidentDetailsComponent);
    http = TestBed.inject(HttpTestingController);
    fixture.detectChanges();
    http.expectOne(url).flush({
      message: '',
      data: {
        ...TEST_INCIDENT,
        images: ['data:image/png;base64,iVBORw0KGgo='],
        previousBooking: {
          bookingId: 76, userId: 2, customerName: 'Max Muster', customerEmail: null,
          start: '2026-12-07T08:00:00Z', end: '2026-12-07T10:00:00Z', checkedOutAt: null
        }
      }
    });
    fixture.detectChanges();
  });

  it('shows the photo and the previous booking', () => {
    const element = fixture.nativeElement as HTMLElement;
    expect(element.querySelectorAll('.incident-photo img').length).toBe(1);
    expect(element.textContent).toContain('Max Muster');
    expect(element.textContent).toContain('Nicht ausgecheckt');
  });

  it('saves status and note, keeping the photos', () => {
    const component = fixture.componentInstance;
    component.status = 'RESOLVED';
    component.note = ' Lampe getauscht ';
    component.save();
    const request = http.expectOne(url);
    expect(request.request.method).toBe('PATCH');
    expect(request.request.body).toEqual({ status: 'RESOLVED', adminNote: 'Lampe getauscht' });
    request.flush({ message: '', data: { ...TEST_INCIDENT, status: 'RESOLVED', adminNote: 'Lampe getauscht' } });
    expect(component.incident!.status).toBe('RESOLVED');
    expect(component.incident!.images!.length).toBe(1);
  });
});

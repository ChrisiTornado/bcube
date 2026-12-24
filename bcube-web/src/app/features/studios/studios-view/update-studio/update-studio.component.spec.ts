import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideHttpClient, withXhr } from '@angular/common/http';
import { HttpTestingController, provideHttpClientTesting } from '@angular/common/http/testing';
import { MessageService } from 'primeng/api';

import { UpdateStudioComponent } from '@features/studios/studios-view/update-studio/update-studio.component';
import { Studio } from '@models/studio.model';

describe('UpdateStudioComponent', () => {
  let component: UpdateStudioComponent;
  let fixture: ComponentFixture<UpdateStudioComponent>;

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [UpdateStudioComponent],
      providers: [provideHttpClient(withXhr()), provideHttpClientTesting(), MessageService]
    })
    .compileComponents();

    fixture = TestBed.createComponent(UpdateStudioComponent);
    component = fixture.componentInstance;
    component.studio = {
      id: 1, smartlockId: 1, name: 'Test Cube', description: 'Test', street: 'Teststraße 1',
      plz: 1010, isActive: true, city: 'Wien', country: 'Österreich', image: [], imageBase64: '',
      hourlyRateCents: 1500
    } as Studio;
    fixture.detectChanges();
  });

  it('should create', () => {
    expect(component).toBeTruthy();
  });

  it('loads the details of a cube that came from the list', () => {
    component.studio = { ...component.studio, equipment: null };
    component.ngOnInit();
    component.openDialog();

    TestBed.inject(HttpTestingController).expectOne(request => request.url.endsWith('/1')).flush({
      message: '',
      data: { ...component.studio, accessInstructions: 'Hintereingang', equipment: [{ category: 'MICROPHONE', name: 'SM7B' }] }
    });

    expect(component.createForm.value.equipment).toEqual([{ category: 'MICROPHONE', name: 'SM7B' }]);
    expect(component.createForm.value.accessInstructions).toBe('Hintereingang');
  });
});

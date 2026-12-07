import { ComponentFixture, TestBed } from '@angular/core/testing';
import { provideNoopAnimations } from '@angular/platform-browser/animations';
import { ConditionReport } from '@models/requests/booking/condition-report';
import { ConditionReportDialogComponent } from '@features/bookings/condition-report/condition-report-dialog.component';

describe('ConditionReportDialogComponent', () => {
  let fixture: ComponentFixture<ConditionReportDialogComponent>;
  let component: ConditionReportDialogComponent;
  let sent: ConditionReport[];

  beforeEach(async () => {
    await TestBed.configureTestingModule({
      imports: [ConditionReportDialogComponent],
      providers: [provideNoopAnimations()]
    }).compileComponents();
    fixture = TestBed.createComponent(ConditionReportDialogComponent);
    component = fixture.componentInstance;
    component.maxImages = 3;
    sent = [];
    component.submitted.subscribe(report => sent.push(report));
  });

  it('asks to choose before sending', () => {
    component.submit();
    expect(component.showChoiceError).toBeTrue();
    expect(sent).toEqual([]);
  });

  it('sends OK without description or photos', () => {
    component.choose(false);
    component.submit();
    expect(sent).toEqual([{ condition: 'OK' }]);
  });

  it('needs a description for a problem and sends the photos', () => {
    component.choose(true);
    component.photos = ['data:image/jpeg;base64,AAAA'];
    component.submit();
    expect(component.showDescriptionError).toBeTrue();
    expect(sent).toEqual([]);

    component.description = '  Lampe kaputt ';
    component.submit();
    expect(sent).toEqual([{ condition: 'ISSUE', description: 'Lampe kaputt', images: ['data:image/jpeg;base64,AAAA'] }]);
  });

  it('removes a photo and resets after closing', () => {
    component.choose(true);
    component.photos = ['a', 'b'];
    component.removePhoto(0);
    expect(component.photos).toEqual(['b']);
    component.reset();
    expect(component.problem).toBeNull();
    expect(component.photos).toEqual([]);
  });
});

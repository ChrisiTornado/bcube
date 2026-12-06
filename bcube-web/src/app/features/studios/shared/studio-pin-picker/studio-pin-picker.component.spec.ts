import { ComponentFixture, TestBed } from '@angular/core/testing';
import { FormBuilder } from '@angular/forms';
import { StudioPinPickerComponent } from './studio-pin-picker.component';
import { studioPositionFields } from '@features/studios/shared/studio-form.util';

describe('StudioPinPickerComponent', () => {
  let fixture: ComponentFixture<StudioPinPickerComponent>;
  let component: StudioPinPickerComponent;
  const fb = new FormBuilder();

  function setup(position: { latitude: number | null; longitude: number | null }, editing = true): void {
    TestBed.configureTestingModule({ imports: [StudioPinPickerComponent] });
    fixture = TestBed.createComponent(StudioPinPickerComponent);
    component = fixture.componentInstance;
    component.form = fb.group({ ...position, pinMoved: false, isActive: true });
    component.editing = editing;
    fixture.detectChanges();
  }

  it('does not load the map until it is opened', () => {
    setup({ latitude: 48.2, longitude: 16.37 });
    expect(component.mapOpen).toBeFalse();
    expect(fixture.nativeElement.querySelector('.pin-map')).toBeNull();
  });

  it('a placed pin is sent; resetting goes back to the stored position', () => {
    setup({ latitude: 48.2, longitude: 16.37 });

    component.placePin(48.25, 16.4);
    fixture.detectChanges();
    expect(studioPositionFields(component.form, true)).toEqual({ latitude: 48.25, longitude: 16.4, isActive: true });
    expect(fixture.nativeElement.textContent).toContain('Pin von Hand gesetzt');

    component.resetPin();
    expect(component.form.value).toEqual(jasmine.objectContaining({ latitude: 48.2, longitude: 16.37, pinMoved: false }));
    expect(studioPositionFields(component.form, true)).toEqual({ isActive: true });
  });

  it('without a pin a new cube sends no position (the address is geocoded) and no active flag', () => {
    setup({ latitude: null, longitude: null }, false);
    expect(studioPositionFields(component.form, false)).toEqual({});
    expect(fixture.nativeElement.textContent).toContain('aus der Adresse bestimmt');
  });
});

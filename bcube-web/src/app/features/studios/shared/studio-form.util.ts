import { AbstractControl, FormBuilder, FormGroup, ValidationErrors, ValidatorFn, Validators } from '@angular/forms';
import { Studio } from '@models/studio.model';

/** Every studio must show exactly `imageCount` images (studio-service's rule, GET /api/studios/rules) everywhere (list, map preview, detail
 * gallery) - enforcing an exact count here at the source (instead of padding a shorter gallery
 * with generic stock photos at display time, which is what used to happen) means what the admin
 * uploaded is always exactly what a visitor sees. */
function exactImageCountValidator(count: number): ValidatorFn {
  return (control: AbstractControl): ValidationErrors | null => {
    const value = control.value;
    const actual = Array.isArray(value) ? value.length : 0;
    return actual === count ? null : { exactImageCount: { required: count, actual } };
  };
}

export function buildStudioForm(fb: FormBuilder, imageCount: number, studio?: Studio): FormGroup {
  return fb.group({
    smartlockId: [studio?.smartlockId ?? null, Validators.required],
    name: [studio?.name ?? null, Validators.required],
    description: [studio?.description ?? null, Validators.required],
    city: [studio?.city ?? null, Validators.required],
    country: [studio?.country ?? null, Validators.required],
    plz: [studio?.plz ?? null, studio ? [Validators.required, Validators.minLength(4)] : Validators.required],
    street: [studio?.street ?? null, Validators.required],
    // Held in euros (not cents) since that's what the admin sees/enters via p-inputNumber's
    // currency mode - converted to hourlyRateCents only at submit time.
    hourlyRate: [studio ? studio.hourlyRateCents / 100 : null, [Validators.required, Validators.min(0.01)]],
    images: [
      studio ? (studio.imageGalleryBase64 ?? [studio.imageBase64]) : null,
      exactImageCountValidator(imageCount)
    ],
    // The map pin. Sent only when the admin placed it (pinMoved); otherwise studio-service
    // geocodes the address (new cube, or changed address) or keeps the position.
    latitude: [studio?.latitude ?? null],
    longitude: [studio?.longitude ?? null],
    pinMoved: [false],
    // "Buchbar": off hides the cube from customers and stops new bookings. Only when editing.
    isActive: [studio?.isActive ?? true]
  });
}

/** The form's position and bookable state as request fields (same rules as the app). */
export function studioPositionFields(form: FormGroup, editing: boolean): { latitude?: number; longitude?: number; isActive?: boolean } {
  const value = form.value;
  const fields: { latitude?: number; longitude?: number; isActive?: boolean } = {};
  if (value.pinMoved && value.latitude != null && value.longitude != null) {
    fields.latitude = value.latitude;
    fields.longitude = value.longitude;
  }
  if (editing) fields.isActive = !!value.isActive;
  return fields;
}

import { AbstractControl, FormArray, FormBuilder, FormGroup, ValidationErrors, ValidatorFn, Validators } from '@angular/forms';
import { EquipmentItem, Studio } from '@models/studio.model';
import { StudioRules } from '@core/services/rules.service';
import { AppValidators } from '@shared/util/validators.util';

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

/** One equipment row: a category key from the rules and a name. */
export function equipmentRow(fb: FormBuilder, item?: EquipmentItem): FormGroup {
  return fb.group({
    category: [item?.category ?? null, Validators.required],
    name: [item?.name ?? '', [Validators.required, AppValidators.line, Validators.maxLength(100)]]
  });
}

export function buildStudioForm(fb: FormBuilder, imageCount: number, studio?: Studio, rules?: StudioRules | null): FormGroup {
  const maxText = rules?.maxTextLength ?? 2000;
  return fb.group({
    // Details. Limits from the studio rules; studio-service checks them again.
    capacity: [studio?.capacity ?? null, [Validators.min(1), Validators.max(rules?.maxCapacity ?? 1000)]],
    sizeSqm: [studio?.sizeSqm ?? null, [Validators.min(1), Validators.max(rules?.maxSizeSqm ?? 100000)]],
    houseRules: [studio?.houseRules ?? '', Validators.maxLength(maxText)],
    accessInstructions: [studio?.accessInstructions ?? '', Validators.maxLength(maxText)],
    equipment: fb.array((studio?.equipment ?? []).map(item => equipmentRow(fb, item)),
      Validators.maxLength(rules?.maxEquipment ?? 1000)),
    name: [studio?.name ?? null, [Validators.required, AppValidators.line]],
    description: [studio?.description ?? null, Validators.required],
    city: [studio?.city ?? null, [Validators.required, AppValidators.name]],
    country: [studio?.country ?? null, [Validators.required, AppValidators.name]],
    plz: [studio?.plz ?? null, [Validators.required, AppValidators.plz]],
    street: [studio?.street ?? null, [Validators.required, AppValidators.line]],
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

/** Puts a loaded studio's details into the form (the edit dialog loads them on opening). */
export function patchStudioDetails(fb: FormBuilder, form: FormGroup, studio: Studio): void {
  form.patchValue({
    capacity: studio.capacity ?? null,
    sizeSqm: studio.sizeSqm ?? null,
    houseRules: studio.houseRules ?? '',
    accessInstructions: studio.accessInstructions ?? ''
  });
  const equipment = form.get('equipment') as FormArray;
  equipment.clear();
  (studio.equipment ?? []).forEach(item => equipment.push(equipmentRow(fb, item)));
}

/**
 * The details as request fields. Empty values clear them (0 / '' / []): studio-service keeps a
 * field only when it is missing, which is what an older app sends.
 */
export function studioDetailFields(form: FormGroup): {
  capacity: number; sizeSqm: number; houseRules: string; accessInstructions: string; equipment: EquipmentItem[];
} {
  const value = form.value;
  return {
    capacity: value.capacity ?? 0,
    sizeSqm: value.sizeSqm ?? 0,
    houseRules: (value.houseRules ?? '').trim(),
    accessInstructions: (value.accessInstructions ?? '').trim(),
    equipment: (value.equipment ?? [])
      .filter((item: EquipmentItem) => item.category && item.name?.trim())
      .map((item: EquipmentItem) => ({ category: item.category, name: item.name.trim() }))
  };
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

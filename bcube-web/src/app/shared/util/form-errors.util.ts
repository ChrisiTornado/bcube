import { AbstractControl } from '@angular/forms';
import { formatErrorMessage } from './validators.util';

/** The field names in the messages (same wording as user-service's validation). */
const LABELS: Record<string, string> = {
  email: 'E-Mail-Adresse',
  password: $localize`Passwort`,
  firstName: $localize`Vorname`,
  lastName: $localize`Nachname`,
  phone: $localize`Telefonnummer`,
  street: $localize`Straße und Hausnummer`,
  plz: 'PLZ',
  city: $localize`Ort`,
  country: $localize`Land`
};

const CHECKS: Record<string, string> = {
  acceptTerms: $localize`Bitte stimme den AGB und der Datenschutzerklärung zu.`,
  confirmAdult: $localize`Bitte bestätige, dass du mindestens 18 Jahre alt bist.`
};

/** The message shown below an invalid field of the auth and profile forms. */
export function formErrorMessage(name: string, control: AbstractControl): string {
  const errors = control.errors ?? {};
  if (CHECKS[name]) return CHECKS[name];
  const label = LABELS[name] ?? $localize`Dieses Feld`;
  if (errors['required']) {
    return name === 'street' ? $localize`Straße und Hausnummer sind erforderlich` : $localize`${label}:label: ist erforderlich`;
  }
  const format = formatErrorMessage(control);
  if (format) return format;
  if (errors['minlength']) return $localize`${label}:label:: mindestens ${errors['minlength'].requiredLength}:requiredLength: Zeichen`;
  if (errors['maxlength']) return $localize`${label}:label:: höchstens ${errors['maxlength'].requiredLength}:requiredLength: Zeichen`;
  return $localize`${label}:label: ist ungültig`;
}

import { AbstractControl } from '@angular/forms';

/** The field names in the messages (same wording as user-service's validation). */
const LABELS: Record<string, string> = {
  email: 'E-Mail-Adresse',
  password: 'Passwort',
  firstName: 'Vorname',
  lastName: 'Nachname',
  phone: 'Telefonnummer',
  street: 'Straße und Hausnummer',
  plz: 'PLZ',
  city: 'Ort',
  country: 'Land'
};

const CHECKS: Record<string, string> = {
  acceptTerms: 'Bitte stimme den AGB und der Datenschutzerklärung zu.',
  confirmAdult: 'Bitte bestätige, dass du mindestens 18 Jahre alt bist.'
};

/** The message shown below an invalid field of the auth and profile forms. */
export function formErrorMessage(name: string, control: AbstractControl): string {
  const errors = control.errors ?? {};
  if (CHECKS[name]) return CHECKS[name];
  const label = LABELS[name] ?? 'Dieses Feld';
  if (errors['required']) {
    return name === 'street' ? 'Straße und Hausnummer sind erforderlich' : `${label} ist erforderlich`;
  }
  if (errors['email']) return 'Bitte gib eine gültige E-Mail-Adresse ein';
  if (errors['minlength']) return `${label}: mindestens ${errors['minlength'].requiredLength} Zeichen`;
  if (errors['maxlength']) return `${label}: höchstens ${errors['maxlength'].requiredLength} Zeichen`;
  return `${label} ist ungültig`;
}

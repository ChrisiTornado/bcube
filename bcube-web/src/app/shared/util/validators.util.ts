import { AbstractControl, ValidationErrors, ValidatorFn } from '@angular/forms';
import { PATTERNS } from './validation-patterns';

type Rule = 'email' | 'phone' | 'plz' | 'name' | 'line' | 'voucherCode';

/** Fails with `{ [rule]: true }` when a filled-in value does not match the rule. */
function matching(rule: Rule): ValidatorFn {
  return (control: AbstractControl): ValidationErrors | null => {
    const value = String(control.value ?? '').trim();
    return value === '' || PATTERNS[rule].test(value) ? null : { [rule]: true };
  };
}

export const AppValidators = {
  email: matching('email'),
  phone: matching('phone'),
  plz: matching('plz'),
  name: matching('name'),
  line: matching('line'),
  voucherCode: matching('voucherCode')
};

const MESSAGES: Record<Rule, string> = {
  email: $localize`Bitte gib eine gültige E-Mail-Adresse ein`,
  phone: $localize`Bitte gib eine gültige Telefonnummer ein`,
  plz: $localize`PLZ: nur Ziffern`,
  name: $localize`Bitte verwende einen Namen ohne die Zeichen < und >`,
  line: $localize`Die Zeichen < und > sind nicht erlaubt`,
  voucherCode: $localize`Gutscheincode: nur Buchstaben, Ziffern, - und _`
};

/** What to say about a value of the wrong form; null when the form is fine (it may still be missing). */
export function formatErrorMessage(control: AbstractControl): string | null {
  const rule = (Object.keys(MESSAGES) as Rule[]).find(key => control.errors?.[key]);
  return rule ? MESSAGES[rule] : null;
}

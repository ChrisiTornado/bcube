import { FormControl, ValidatorFn } from '@angular/forms';
import { AppValidators, formatErrorMessage } from './validators.util';

describe('AppValidators', () => {
  const accepts = (validator: ValidatorFn, value: string) => validator(new FormControl(value)) === null;

  it('accepts usual input, also with slashes, apostrophes and words that look like SQL', () => {
    expect(accepts(AppValidators.email, 'max@bcube')).toBeTrue();
    expect(accepts(AppValidators.phone, '+43 664 1234567')).toBeTrue();
    expect(accepts(AppValidators.phone, '06641234567')).toBeTrue();
    expect(accepts(AppValidators.phone, '0664/123-45 67')).toBeTrue();
    expect(accepts(AppValidators.phone, '0664 / 1234567')).toBeTrue();
    expect(accepts(AppValidators.plz, '1010')).toBeTrue();
    expect(accepts(AppValidators.name, "O'Brien-Müller")).toBeTrue();
    expect(accepts(AppValidators.line, "Gasse 1/2/3; DROP TABLE users; --")).toBeTrue();
    expect(accepts(AppValidators.voucherCode, 'SOMMER-24')).toBeTrue();
  });

  it('leaves an empty value to "required"', () => {
    for (const validator of Object.values(AppValidators)) expect(accepts(validator, '')).toBeTrue();
  });

  it('rejects input of the wrong form', () => {
    expect(accepts(AppValidators.email, 'max.bcube.at')).toBeFalse();
    expect(accepts(AppValidators.phone, 'abc')).toBeFalse();
    expect(accepts(AppValidators.phone, '12+34')).toBeFalse();
    expect(accepts(AppValidators.plz, '10a0')).toBeFalse();
    expect(accepts(AppValidators.name, '<script>')).toBeFalse();
    expect(accepts(AppValidators.line, '<b>')).toBeFalse();
    expect(accepts(AppValidators.voucherCode, 'two words')).toBeFalse();
  });

  it('names what is wrong', () => {
    const control = new FormControl('abc', AppValidators.phone);
    expect(formatErrorMessage(control)).toContain('Telefonnummer');
    expect(formatErrorMessage(new FormControl('1', AppValidators.plz))).toContain('PLZ');
  });
});

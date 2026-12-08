import { activateLanguage, appLocale, currentLanguage, languageChoice, resolveLanguage } from './language';

describe('language', () => {
  afterEach(() => {
    localStorage.removeItem('bcube.language');
    activateLanguage('de');
  });

  it('follows the browser when nothing is chosen', () => {
    localStorage.removeItem('bcube.language');
    expect(languageChoice()).toBe('system');
    const expected = navigator.language.toLowerCase().startsWith('de') ? 'de' : 'en';
    expect(resolveLanguage()).toBe(expected);
  });

  it('uses a stored choice', () => {
    localStorage.setItem('bcube.language', 'en');
    expect(languageChoice()).toBe('en');
    expect(resolveLanguage()).toBe('en');
  });

  it('ignores unknown stored values', () => {
    localStorage.setItem('bcube.language', 'fr');
    expect(languageChoice()).toBe('system');
  });

  it('maps the active language to a locale', () => {
    activateLanguage('en');
    expect(currentLanguage()).toBe('en');
    expect(appLocale()).toBe('en-GB');
    activateLanguage('de');
    expect(appLocale()).toBe('de-AT');
  });
});

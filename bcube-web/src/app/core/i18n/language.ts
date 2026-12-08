/**
 * The page's language: German (the source texts) or English, loaded in main.ts before the app
 * starts. 'system' follows the browser (German browsers German, others English). Switching
 * reloads the page, so every text, date and price is in the new language. Same choices as the app.
 */
export type AppLanguage = 'de' | 'en';
export type LanguageChoice = AppLanguage | 'system';

const STORAGE_KEY = 'bcube.language';
let active: AppLanguage = 'de';

export function languageChoice(): LanguageChoice {
  const stored = safeStorage()?.getItem(STORAGE_KEY);
  return stored === 'de' || stored === 'en' ? stored : 'system';
}

/** What main.ts loads: the stored choice, else the browser's language. */
export function resolveLanguage(): AppLanguage {
  const choice = languageChoice();
  if (choice !== 'system') return choice;
  const browser = typeof navigator !== 'undefined' ? navigator.language ?? '' : '';
  return browser.toLowerCase().startsWith('de') ? 'de' : 'en';
}

export function activateLanguage(language: AppLanguage): void {
  active = language;
}

export function currentLanguage(): AppLanguage {
  return active;
}

/** For Intl, pipes and calendars: Austrian German or British English (24 h, day first). */
export function appLocale(): 'de-AT' | 'en-GB' {
  return active === 'en' ? 'en-GB' : 'de-AT';
}

/** Stores the choice and reloads the page in it. */
export function chooseLanguage(choice: LanguageChoice): void {
  const storage = safeStorage();
  if (choice === 'system') storage?.removeItem(STORAGE_KEY);
  else storage?.setItem(STORAGE_KEY, choice);
  if (resolveLanguage() !== active) window.location.reload();
}

function safeStorage(): Storage | null {
  try {
    return typeof localStorage !== 'undefined' ? localStorage : null;
  } catch {
    return null;
  }
}

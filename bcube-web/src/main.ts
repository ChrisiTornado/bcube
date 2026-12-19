import { loadTranslations } from '@angular/localize';
import { activateLanguage, resolveLanguage } from './app/core/i18n/language';

/**
 * German is the source language. English translations load before any app code runs: texts
 * marked with $localize are translated when they are evaluated, also those of module constants.
 */
void (async () => {
  const language = resolveLanguage();
  if (language === 'en') {
    try {
      const file = await fetch('/assets/i18n/en.json').then(response => response.json());
      loadTranslations(file.translations);
      $localize.locale = 'en';
    } catch {
      // Without the file the page stays German rather than not starting.
    }
  }
  activateLanguage($localize.locale === 'en' ? 'en' : 'de');
  document.documentElement.lang = $localize.locale === 'en' ? 'en' : 'de';
  const { bootstrap } = await import('./bootstrap');
  bootstrap();
})();

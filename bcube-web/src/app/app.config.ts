import { ApplicationConfig, LOCALE_ID, inject, provideAppInitializer } from '@angular/core';
import { firstValueFrom } from 'rxjs';
import { RulesService } from '@core/services/rules.service';
import { provideRouter } from '@angular/router';
import { routes } from './app.routes';
import { provideHttpClient, withInterceptorsFromDi, withXhr } from '@angular/common/http';
import { provideAnimations } from '@angular/platform-browser/animations';
import { MessageService } from "primeng/api";
import { ConfirmationService } from 'primeng/api';
import { providePrimeNG } from 'primeng/config';
import { BcubePreset } from '@core/theme/bcube.preset';
import { HTTP_INTERCEPTORS } from '@angular/common/http';
import { InterceptorService } from '@core/interceptors/interceptor.service';
import { registerLocaleData } from '@angular/common';
import localeDe from '@angular/common/locales/de';
import localeDeAt from '@angular/common/locales/de-AT';
import localeEnGb from '@angular/common/locales/en-GB';
import { appLocale } from '@core/i18n/language';

registerLocaleData(localeDe);
registerLocaleData(localeDeAt);
registerLocaleData(localeEnGb);
export const appConfig: ApplicationConfig = {
  providers: [
    provideRouter(routes),
    provideHttpClient(withXhr(), withInterceptorsFromDi()),
    provideAnimations(),
    // Black/orange brand theme: buttons are themed here (see core/theme/bcube.preset.ts);
    // other components are still themed via global/::ng-deep CSS.
    providePrimeNG({ theme: { preset: BcubePreset, options: { darkModeSelector: false } } }),
    // The backend's booking and studio rules, before the first form needs them.
    provideAppInitializer(() => firstValueFrom(inject(RulesService).load())),
    MessageService,
    ConfirmationService,
    {
      provide: HTTP_INTERCEPTORS,
      useClass: InterceptorService,
      multi: true
    },
    {
      provide: LOCALE_ID,
      // Pipes (date, currency) in the page's language (see core/i18n/language.ts).
      useFactory: appLocale
    }
  ]
};

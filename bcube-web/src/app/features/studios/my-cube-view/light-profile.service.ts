import { Injectable } from '@angular/core';
import { Observable, of } from 'rxjs';
import { DEFAULT_LIGHT_PROFILE, LightProfile } from './light-profile';

/**
 * PLACEHOLDER - there is no backend for light profiles yet. Profiles live in this browser's
 * localStorage only and are NOT applied in any studio. The Observable signatures are what an HTTP
 * implementation would return, so only this file has to change later.
 */
@Injectable({ providedIn: 'root' })
export class LightProfileService {
  load(userId: number): Observable<LightProfile> {
    try {
      const stored = localStorage.getItem(this.key(userId));
      // Spread over the defaults so profiles saved before a setting existed stay complete.
      const profile = { ...DEFAULT_LIGHT_PROFILE, ...(stored ? (JSON.parse(stored) as Partial<LightProfile>) : {}) };
      // A mode that has since been removed must not leave the page without controls.
      if (!['white', 'color', 'scene'].includes(profile.mode)) {
        profile.mode = DEFAULT_LIGHT_PROFILE.mode;
      }
      return of(profile);
    } catch {
      return of({ ...DEFAULT_LIGHT_PROFILE });
    }
  }

  save(userId: number, profile: LightProfile): Observable<LightProfile> {
    localStorage.setItem(this.key(userId), JSON.stringify(profile));
    return of({ ...profile });
  }

  /** MOCK suggestion, only used to preview the banner via /my-cube?suggestion=1. */
  mockSuggestion(): LightProfile {
    return { ...DEFAULT_LIGHT_PROFILE, brightness: 45, colorTem: 3000 };
  }

  private key(userId: number): string {
    return `mock_light_profile_v2_${userId}`;
  }
}

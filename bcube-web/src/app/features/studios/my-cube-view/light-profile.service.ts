import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { Observable, map, shareReplay } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { DEFAULT_LIGHT_PROFILE, LightProfile } from './light-profile';

/** user-service's LightRules: the ranges of the studio's strip and the defaults. */
export interface LightRules {
  brightnessMin: number;
  brightnessMax: number;
  colorTemMin: number;
  colorTemMax: number;
  modes: string[];
  scenes: string[];
  defaults: LightProfile;
}

interface LightProfileResponse {
  profile: LightProfile;
  /** false: the user never saved one; these are the defaults. */
  saved: boolean;
  updatedAt: string | null;
}

/**
 * The signed-in user's light profile, stored by user-service: the same in web and app, and every
 * change is kept for the recommendations. Guests only try it out (nothing is stored).
 */
@Injectable({ providedIn: 'root' })
export class LightProfileService {
  private rules$?: Observable<LightRules>;

  constructor(private readonly http: HttpClient) {}

  rules(): Observable<LightRules> {
    this.rules$ ??= this.http.get<ApiResponse<LightRules>>(`${environment.userApiUrl}/light-rules`).pipe(
      map(res => res.data),
      shareReplay(1)
    );
    return this.rules$;
  }

  load(): Observable<LightProfile> {
    return this.http.get<ApiResponse<LightProfileResponse>>(`${environment.userApiUrl}/me/light-profile`).pipe(
      map(res => ({ ...DEFAULT_LIGHT_PROFILE, ...res.data.profile }))
    );
  }

  save(profile: LightProfile): Observable<LightProfile> {
    return this.http.put<ApiResponse<LightProfileResponse>>(`${environment.userApiUrl}/me/light-profile`, profile).pipe(
      map(res => ({ ...DEFAULT_LIGHT_PROFILE, ...res.data.profile }))
    );
  }

  /** MOCK suggestion, only used to preview the banner via /my-cube?suggestion=1. */
  mockSuggestion(): LightProfile {
    return { ...DEFAULT_LIGHT_PROFILE, brightness: 45, colorTem: 3000 };
  }
}

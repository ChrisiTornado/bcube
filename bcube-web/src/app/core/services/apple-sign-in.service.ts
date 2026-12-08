import { Injectable } from '@angular/core';
import { HttpClient } from '@angular/common/http';
import { firstValueFrom } from 'rxjs';
import { environment } from '@environments/environment';
import { ApiResponse } from '@models/responses/api-response';
import { JwtResponse } from '@models/responses/user/jwt-response';

/** The parts of Apple's JS SDK (appleid.auth.js) used here. */
interface AppleIdAuth {
  init(config: { clientId: string; scope: string; redirectURI: string; usePopup: boolean; nonce: string; state?: string }): void;
  signIn(): Promise<{ authorization: { id_token: string; code?: string }; user?: { name?: { firstName?: string; lastName?: string } } }>;
}

const SDK_URL = 'https://appleid.cdn-apple.com/appleauth/static/jsapi/appleid/1/en_US/appleid.auth.js';

/**
 * Sign in with Apple on the web: Apple's popup returns an identity token, which user-service
 * checks (/api/auth/apple) like the iOS app's. Shown only when environment.appleServicesId is set
 * (the Services ID registered for bcube.at; Apple doesn't allow localhost).
 */
@Injectable({ providedIn: 'root' })
export class AppleSignInService {
  private sdk?: Promise<AppleIdAuth>;

  constructor(private readonly http: HttpClient) {}

  get enabled(): boolean {
    return !!(environment as { appleServicesId?: string }).appleServicesId;
  }

  /** Resolves with our sign-in response; rejects when the popup is closed or the server refuses. */
  async signIn(): Promise<ApiResponse<JwtResponse>> {
    const apple = await this.loadSdk();
    const nonce = randomHex(32);
    apple.init({
      clientId: (environment as { appleServicesId?: string }).appleServicesId!,
      scope: 'name email',
      redirectURI: `${window.location.origin}/auth/apple`,
      usePopup: true,
      nonce: await sha256Hex(nonce)
    });
    const result = await apple.signIn();
    return firstValueFrom(this.http.post<ApiResponse<JwtResponse>>(`${environment.authUrl}/apple`, {
      identityToken: result.authorization.id_token,
      nonce,
      firstName: result.user?.name?.firstName ?? null,
      lastName: result.user?.name?.lastName ?? null,
      // Exchanged for a token that is revoked when the account is deleted (App Store rule).
      authorizationCode: result.authorization.code ?? null,
      web: true
    }));
  }

  private loadSdk(): Promise<AppleIdAuth> {
    this.sdk ??= new Promise((resolve, reject) => {
      const existing = (window as unknown as { AppleID?: { auth: AppleIdAuth } }).AppleID;
      if (existing) {
        resolve(existing.auth);
        return;
      }
      const script = document.createElement('script');
      script.src = SDK_URL;
      script.async = true;
      script.onload = () => resolve((window as unknown as { AppleID: { auth: AppleIdAuth } }).AppleID.auth);
      script.onerror = () => {
        this.sdk = undefined;
        reject(new Error('apple-sdk'));
      };
      document.head.appendChild(script);
    });
    return this.sdk;
  }
}

function randomHex(bytes: number): string {
  return Array.from(crypto.getRandomValues(new Uint8Array(bytes)), b => b.toString(16).padStart(2, '0')).join('');
}

export async function sha256Hex(value: string): Promise<string> {
  const digest = await crypto.subtle.digest('SHA-256', new TextEncoder().encode(value));
  return Array.from(new Uint8Array(digest), b => b.toString(16).padStart(2, '0')).join('');
}

export interface JwtResponse {
  token: string;
  type: string;
  id: number;
  email: string;
  role: 'USER' | 'ADMIN';
  firstName?: string;
  lastName?: string;
  phone?: string;
  /** False: name, phone or address are missing (Google sign-in, or an account from before the address). */
  profileComplete?: boolean;
  authProvider?: 'LOCAL' | 'GOOGLE' | 'APPLE';
  /** Only for the app: the web gets it as HttpOnly cookie instead (see AuthService). */
  refreshToken?: string;
  /** False: ask for the current terms and the age before anything else. */
  termsAccepted?: boolean;
  /** False: the address still has to be confirmed with the mailed code. */
  emailVerified?: boolean;
  /** The account's language: the page switches to it after signing in. */
  language?: 'de' | 'en';
}
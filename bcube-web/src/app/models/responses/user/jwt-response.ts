export interface JwtResponse {
  token: string;
  type: string;
  id: number;
  email: string;
  role: 'USER' | 'ADMIN';
  firstName?: string;
  lastName?: string;
  phone?: string;
  /** Only meaningful for social-login (Google may not return every required field). */
  profileComplete?: boolean;
  authProvider?: 'LOCAL' | 'GOOGLE';
  /** Only for the app: the web gets it as HttpOnly cookie instead (see AuthService). */
  refreshToken?: string;
  /** False: ask for the current terms and the age before anything else. */
  termsAccepted?: boolean;
}
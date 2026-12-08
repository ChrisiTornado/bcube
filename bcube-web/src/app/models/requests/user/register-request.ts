export interface RegisterRequest {
  email: string;
  password: string;
  firstName: string;
  lastName: string;
  phone: string;
  /** AGB + privacy policy, and being at least 18: both required by user-service. */
  acceptTerms: boolean;
  confirmAdult: boolean;
}
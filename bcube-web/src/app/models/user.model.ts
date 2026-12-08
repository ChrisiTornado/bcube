export interface User {
  id: number;
  email: string;
  role: 'USER' | 'ADMIN';
  firstName?: string;
  lastName?: string;
  phone?: string;
  isAdmin?: boolean;
  /** Google-provided fields (firstName/lastName/email) are locked in the UI once set - see profile-complete.util. */
  authProvider?: 'LOCAL' | 'GOOGLE';
  /** False: the current terms (and the age) still have to be accepted; undefined = not known yet. */
  termsAccepted?: boolean;
  /** Optional, for the invoice. */
  billingAddress?: BillingAddress | null;
  /** The reminder email before a booking. */
  bookingReminders?: boolean;
}

export interface BillingAddress {
  company?: string | null;
  vatId?: string | null;
  street?: string | null;
  plz?: string | null;
  city?: string | null;
  country?: string | null;
}
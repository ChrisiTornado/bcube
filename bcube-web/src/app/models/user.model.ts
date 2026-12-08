export interface User {
  id: number;
  email: string;
  role: 'USER' | 'ADMIN';
  firstName?: string;
  lastName?: string;
  phone?: string;
  isAdmin?: boolean;
  /** Google-provided fields (firstName/lastName/email) are locked in the UI once set - see profile-complete.util. */
  authProvider?: 'LOCAL' | 'GOOGLE' | 'APPLE';
  /** False: the current terms (and the age) still have to be accepted; undefined = not known yet. */
  termsAccepted?: boolean;
  /** The address (asked at registration, printed on invoices). */
  street?: string | null;
  plz?: string | null;
  city?: string | null;
  country?: string | null;
  /** From user-service: name, phone and address are there. Undefined = not known yet. */
  profileComplete?: boolean;
  /** The reminder email before a booking. */
  bookingReminders?: boolean;
  /** False: an e-mail sign-up that hasn't entered its code yet (booking is blocked). Undefined = not known. */
  emailVerified?: boolean;
  /** A new address from the profile, waiting for its code. */
  pendingEmail?: string | null;
  /** The account's language ('de' | 'en'); web, app and emails use it. */
  language?: 'de' | 'en';
}
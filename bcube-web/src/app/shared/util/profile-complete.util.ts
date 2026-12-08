import { User } from '@models/user.model';

type ProfileFields = Pick<User, 'firstName' | 'lastName' | 'phone' | 'street' | 'plz' | 'city' | 'country' | 'profileComplete' | 'termsAccepted'>;

/**
 * Google sign-in never returns a phone number or an address (and occasionally no name), and
 * accounts from before the address was asked for have none, so an account can be missing
 * required fields. Used both by the completion dialog and by profileCompleteGuard, which blocks
 * the rest of the app until this is true.
 */
export function isProfileComplete(user: ProfileFields | null | undefined): boolean {
  return hasProfileFields(user) && user?.termsAccepted !== false;
}

/** Name, phone and address are there (user-service says so; the terms are a separate step). */
export function hasProfileFields(user: ProfileFields | null | undefined): boolean {
  if (!user) return false;
  if (user.profileComplete !== undefined) return user.profileComplete;
  return !!user.firstName && !!user.lastName && !!user.phone;
}

/** Street, postcode, city and country are all there. */
export function hasAddress(user: Pick<User, 'street' | 'plz' | 'city' | 'country'> | null | undefined): boolean {
  return !!user?.street && !!user?.plz && !!user?.city && !!user?.country;
}

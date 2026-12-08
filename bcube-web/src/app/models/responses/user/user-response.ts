/** Mirrors com.bcube.userservice.service.dto.response.UserResponse (user-service). */
export interface UserResponse {
    id: number;
    isAdmin: boolean;
    email: string;
    phone: string;
    firstName: string;
    lastName: string;
    authProvider: 'LOCAL' | 'GOOGLE' | 'APPLE';
    street?: string | null;
    plz?: string | null;
    city?: string | null;
    country?: string | null;
    profileComplete?: boolean;
    termsAccepted?: boolean;
    bookingReminders?: boolean;
    emailVerified?: boolean;
    pendingEmail?: string | null;
    language?: 'de' | 'en';
}
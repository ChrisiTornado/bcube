export interface UpdateUserRequest {
    id: number;
    email: string;
    isAdmin: boolean;
    firstName: string;
    lastName: string;
    phone: string;
    /** Required for the own profile (PUT /me); the admin's edit leaves the address as it is. */
    street?: string;
    plz?: string;
    city?: string;
    country?: string;
}
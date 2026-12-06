export interface UpdateStudioRequest {
    id: number,
    smartlockId: number;
    name: string;
    description: string;
    street: string;
    plz: number;
    city: string;
    country: string;
    image: number[];
    images: number[][];
    hourlyRateCents: number;
    /** Only when the admin placed the pin; otherwise the address is geocoded. */
    latitude?: number;
    longitude?: number;
    /** "Buchbar". */
    isActive?: boolean;
}

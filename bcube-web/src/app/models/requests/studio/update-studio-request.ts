import { EquipmentItem } from '@models/studio.model';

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
    /** Details (see StudioDetailFields): always sent by the web once loaded, so it can clear them. */
    capacity?: number;
    sizeSqm?: number;
    houseRules?: string;
    accessInstructions?: string;
    equipment?: EquipmentItem[];
    /** "Buchbar". */
    isActive?: boolean;
}

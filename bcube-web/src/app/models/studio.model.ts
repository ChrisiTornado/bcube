export interface Studio {
    id: number;
    /** Null until a lock is added on the admin's lock page. */
    smartlockId: number | null;
    name: string;
    description: string;
    street: string;
    plz: number;
    isActive: boolean;
    city: string;
    country: string;
    latitude?: number | null;
    longitude?: number | null;
    image: number[];
    imageBase64: string;
    imageGalleryBase64?: string[];
    hourlyRateCents: number;
    /** People the cube is made for, its size; null = not stated. */
    capacity?: number | null;
    sizeSqm?: number | null;
    houseRules?: string | null;
    /** Detail view only (undefined in lists). */
    equipment?: EquipmentItem[] | null;
    /** Admins only: customers get it with their confirmed booking. */
    accessInstructions?: string | null;
}

/** One piece of equipment; `category` is a key of the studio rules' equipmentCategories. */
export interface EquipmentItem {
    category: string;
    name: string;
}

import { BookingStatus } from "@models/booking-status.model";
import { Studio } from "@models/studio.model";
import { User } from "@models/user.model";

export interface BookingDetailsResponse {
    id: number;
    user: User;
    // Nullable defensively - see booking.model.ts.
    studio: Studio | null;
    date: string;
    startTime: string;
    endTime: string;
    status: BookingStatus;
    createdAt: string;
    accessCode: string | null;
    clientSecret: string | null;
    amountDueCents: number | null;
    /** Set once the customer checked in (the access code is only sent to customers afterwards). */
    checkedInAt: string | null;
    checkedOutAt: string | null;
    /** From when the customer can check in (booking-service's rules). */
    checkInOpensAt: string | null;
    /** When the lock accepts the access code (only sent with the code). */
    accessCodeValidFrom?: string | null;
    /** When the code was first entered at the door. */
    doorEntryAt?: string | null;
    accessCodeValidUntil?: string | null;
    /** Paid, but the door code is not on the lock yet (Nuki unreachable); retried in the background. */
    accessCodePending?: boolean;
    /** How to get in (entrance, floor, the lock), for confirmed bookings. */
    accessInstructions?: string | null;
}
export type IncidentStatus = 'OPEN' | 'IN_PROGRESS' | 'RESOLVED';

/** booking-service's IncidentResponse: a problem reported at check-in or check-out. */
export interface IncidentResponse {
  id: number;
  bookingId: number;
  studioId: number;
  studioName: string;
  userId: number;
  customerName: string;
  customerEmail: string | null;
  customerPhone: string | null;
  phase: 'CHECK_IN' | 'CHECK_OUT';
  description: string;
  status: IncidentStatus;
  adminNote: string | null;
  createdAt: string;
  resolvedAt: string | null;
  bookingStart: string | null;
  bookingEnd: string | null;
  imageCount: number;
  /** Data URLs; details only. */
  images: string[] | null;
  /** The cube's booking just before; details only. */
  previousBooking: PreviousBooking | null;
}

export interface PreviousBooking {
  bookingId: number;
  userId: number;
  customerName: string;
  customerEmail: string | null;
  start: string;
  end: string;
  checkedOutAt: string | null;
}

export const INCIDENT_STATUS_LABELS: Record<IncidentStatus, string> = {
  OPEN: $localize`Offen`,
  IN_PROGRESS: $localize`In Bearbeitung`,
  RESOLVED: $localize`Erledigt`
};

export interface PendingVisit {
  bookingId: number;
  step: 'CHECK_IN' | 'CHECK_OUT';
  studioName: string;
  startTime: string;
  endTime: string;
}

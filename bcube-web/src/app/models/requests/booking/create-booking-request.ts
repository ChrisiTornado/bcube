export interface CreateBookingRequest {
    userID: number,
    studioID: number,
    smartlockID: number | null,
    date: string,
    startTime: string,
    endTime: string,
    voucherCode?: string
}
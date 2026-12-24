package com.bcube.bookingservice.service.dto.response;

import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.Instant;
import java.time.LocalDate;

@Data
@AllArgsConstructor
public class BookingDetailsResponse {
    private Long id;
    private UserDto user;
    private StudioDto studio;
    private LocalDate date;
    private Instant startTime;
    private Instant endTime;
    private BookingStatus status;
    private Instant createdAt;

    private String accessCode;

    // Both null/0 once the booking is already CONFIRMED (FREE path); populated when money is
    // still owed so the frontend can mount Stripe Elements against this PaymentIntent.
    private String clientSecret;
    private Integer amountDueCents;

    /** Check-in / check-out times (null until done) and when the check-in opens. The access code
     *  above is only filled for customers from {@link #accessCodeVisibleFrom} on (admins always see it). */
    private Instant checkedInAt;
    private Instant checkedOutAt;
    private Instant checkInOpensAt;

    /** When the lock accepts the access code (only with the code). */
    private Instant accessCodeValidFrom;
    private Instant accessCodeValidUntil;

    /** How to get in (entrance, floor, the lock): the cube's instructions, for confirmed bookings. */
    private String accessInstructions;

    /**
     * The door code for the app to keep on the phone before it is shown (from
     * accessCodeOfflineHoursBefore before the start), so it works without signal at the door. The
     * app shows it only from accessCodeVisibleFrom on, like {@link #accessCode}; null otherwise.
     */
    private String offlineAccessCode;

    /** Paid, but the door code is not on the lock yet (retried in the background; the team is told). */
    private boolean accessCodePending;

    /** From when the customer sees the door code (and gets it by mail). */
    private Instant accessCodeVisibleFrom;

    /** When the code was first entered at the door (from the lock's log); null until then. */
    private Instant doorEntryAt;
}

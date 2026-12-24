package com.bcube.bookingservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;
import java.time.LocalDate;

@Entity
@Table(name = "bookings")
@Data
@Builder
@AllArgsConstructor
@NoArgsConstructor
public class Booking {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "studio_id", nullable = false)
    private Long studioId;

    // Nullable at the DB level on purpose: ddl-auto=update would fail booting against the
    // existing non-empty bookings table if this were added NOT NULL. Every new booking sets it.
    @Column(name = "smartlock_id")
    private Long smartlockId;

    @Column(nullable = false)
    private LocalDate date;

    @Column(name = "start_time", nullable = false)
    private Instant startTime;

    @Column(name = "end_time", nullable = false)
    private Instant endTime;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private BookingStatus status;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    // Nullable: null means "no reminder sent yet". Set once BookingReminderService has emailed
    // the user, so the fixed-delay job never double-sends on its next run.
    @Column(name = "reminder_sent_at")
    private Instant reminderSentAt;

    // Set once the mail with the door code went out; cleared when the booking gets a new code.
    @Column(name = "code_mail_sent_at")
    private Instant codeMailSentAt;

    // When the code was first entered at the door; asks the customer to check in.
    @Column(name = "door_entry_at")
    private Instant doorEntryAt;

    // Set once payment-service was asked for the invoice (after check-out or a storno).
    @Column(name = "invoiced_at")
    private Instant invoicedAt;

    // Set by the customer's check-in.
    @Column(name = "checked_in_at")
    private Instant checkedInAt;

    // Set by the check-out (also ends the booking: DONE). Leaving early changes nothing else.
    @Column(name = "checked_out_at")
    private Instant checkedOutAt;

    // Set when a confirmed booking's door code could not be created (Nuki unreachable); cleared once
    // it is on the lock. AccessCodeRetryService keeps trying meanwhile.
    @Column(name = "access_pending_since")
    private Instant accessPendingSince;

    // When the team was told the code is still missing (once per booking).
    @Column(name = "access_alert_sent_at")
    private Instant accessAlertSentAt;

    @PrePersist
    public void prePersist() {
        this.createdAt = Instant.now();
        if (this.status == null) {
            this.status = BookingStatus.CONFIRMED;
        }
    }
}

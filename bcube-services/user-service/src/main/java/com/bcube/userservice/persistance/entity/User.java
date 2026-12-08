package com.bcube.userservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(name = "users")
@Data
@AllArgsConstructor
@NoArgsConstructor
@Builder
public class User {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(unique = true, nullable = false)
    private String email;

    @Column(nullable = false)
    private String password;

    @Column
    private String firstName;

    @Column
    private String lastName;

    @Column
    private String phone;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false)
    private Role role;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column
    private String resetCode;

    @Column
    private Instant resetCodeExpiresAt;

    @Column
    private Instant resetVerifiedAt;

    /** SHA-256 of the single-use token returned by verify-code; required by change-password. */
    @Column(name = "reset_token_hash", length = 64)
    private String resetTokenHash;

    /** Failed verify-code attempts against the current resetCode - reset to 0 whenever a fresh
     * code is issued, invalidated once it reaches the lockout threshold (see AuthServiceImpl). */
    @Column(nullable = false)
    @Builder.Default
    private int resetCodeAttempts = 0;

    @Enumerated(EnumType.STRING)
    @Column
    @Builder.Default
    private AuthProvider authProvider = AuthProvider.LOCAL;

    @Column
    private String providerId;

    /** The terms version (bcube.legal.terms-version) the user accepted, and when. */
    @Column(name = "terms_version", length = 20)
    private String termsVersion;

    @Column(name = "terms_accepted_at")
    private Instant termsAcceptedAt;

    /** When the user confirmed being at least 18. */
    @Column(name = "adult_confirmed_at")
    private Instant adultConfirmedAt;

    @Column(name = "billing_company", length = 100)
    private String billingCompany;

    @Column(name = "billing_vat_id", length = 20)
    private String billingVatId;

    @Column(name = "billing_street", length = 100)
    private String billingStreet;

    @Column(name = "billing_plz", length = 10)
    private String billingPlz;

    @Column(name = "billing_city", length = 60)
    private String billingCity;

    @Column(name = "billing_country", length = 60)
    private String billingCountry;

    /** The reminder email before a booking (on by default). */
    @Column(name = "booking_reminders", nullable = false)
    @Builder.Default
    private boolean bookingReminders = true;

    @PrePersist
    public void prePersist() {
        this.createdAt = Instant.now();
    }
}
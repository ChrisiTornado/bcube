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

    /** Sign in with Apple: the refresh token (encrypted, see AppleTokens) and the client it belongs to, revoked on deletion. */
    @Column(name = "apple_refresh_token", length = 1000)
    private String appleRefreshToken;

    @Column(name = "apple_client_id", length = 100)
    private String appleClientId;

    /** The terms version (bcube.legal.terms-version) the user accepted, and when. */
    @Column(name = "terms_version", length = 20)
    private String termsVersion;

    @Column(name = "terms_accepted_at")
    private Instant termsAcceptedAt;

    /** When the user confirmed being at least 18. */
    @Column(name = "adult_confirmed_at")
    private Instant adultConfirmedAt;

    /** The address (asked at registration, printed on invoices). */
    @Column(name = "street", length = 100)
    private String street;

    @Column(name = "plz", length = 10)
    private String plz;

    @Column(name = "city", length = 60)
    private String city;

    @Column(name = "country", length = 60)
    private String country;

    /** The reminder email before a booking (on by default). */
    @Column(name = "booking_reminders", nullable = false)
    @Builder.Default
    private boolean bookingReminders = true;

    /** "de" or "en": the language bcube last ran in for this user; emails use it. */
    @Column(name = "language", length = 2, nullable = false)
    @Builder.Default
    private String language = "de";

    /** When the address was confirmed; null = an e-mail sign-up that hasn't entered its code yet (cannot sign in). */
    @Column(name = "email_verified_at")
    private Instant emailVerifiedAt;

    /** A new address from the profile, used once its code is entered; until then the old one stays. */
    @Column(name = "pending_email")
    private String pendingEmail;

    @Column(name = "email_code_hash", length = 100)
    private String emailCodeHash;

    @Column(name = "email_code_expires_at")
    private Instant emailCodeExpiresAt;

    @Column(name = "email_code_attempts", nullable = false)
    @Builder.Default
    private int emailCodeAttempts = 0;

    public boolean isEmailVerified() {
        return emailVerifiedAt != null;
    }

    /** Name, phone and address are there (Google leaves out the phone and the address). Admins need none of it. */
    public boolean hasCompleteProfile() {
        // Admins are operators, not customers: no address or phone needed to sign in.
        if (role == Role.ADMIN) {
            return true;
        }
        return java.util.stream.Stream.of(firstName, lastName, phone, street, plz, city, country)
                .allMatch(value -> value != null && !value.isBlank());
    }

    @PrePersist
    public void prePersist() {
        this.createdAt = Instant.now();
    }
}
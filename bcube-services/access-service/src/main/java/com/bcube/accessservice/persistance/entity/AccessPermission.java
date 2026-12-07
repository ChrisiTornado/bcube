package com.bcube.accessservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(
        name="access_permissions"
)
@AllArgsConstructor
@NoArgsConstructor
@Data
@Builder
public class AccessPermission {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "smartlock_id", nullable = false)
    private Long smartLockId;

    @Column(name = "booking_id", nullable = false)
    private Long bookingId;

    @Column(name = "access_code", nullable = false)
    private String accessCode;

    @Column(name = "valid_from", nullable = false)
    private Instant validFrom;

    @Column(name = "valid_until", nullable = false)
    private Instant validUntil;

    /** The booking was cancelled (or its code replaced): the code is no longer shown. */
    @Column(name = "revoke_requested_at")
    private Instant revokeRequestedAt;

    /** The code is gone from the Nuki lock (revoked, or past its validity). */
    @Column(name = "nuki_removed_at")
    private Instant nukiRemovedAt;

    /** Removal was retried for 7 days without success; no longer tried (see NukiCleanupService). */
    @Column(name = "nuki_removal_given_up_at")
    private Instant nukiRemovalGivenUpAt;
}

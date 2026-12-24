package com.bcube.studioservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

@Entity
@Table(name = "studios")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class Studio {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    /** The one lock of this cube, managed on the admin's lock page; without it customers don't see the cube. */
    @Column(name="smartlock_id", unique = true)
    private Long smartlockId;

    @Column(nullable = false, length = 50)
    private String name;

    @Column(nullable = false, length = 1000)
    private String description;

    @Column(nullable = false, length = 50)
    private String street;

    @Column(nullable = false)
    private int plz;

    @Column(nullable = false, length = 50)
    private String city;

    @Column(nullable = false, length = 50)
    private String country;

    @Column
    private Double latitude;

    @Column
    private Double longitude;

    @Column(name = "is_active", nullable = false)
    private boolean isActive;

    // Nullable at the DB level on purpose: ddl-auto=update would fail booting against the existing
    // non-empty studios table if this were added NOT NULL. Required-ness is enforced at the request-DTO
    // validation layer instead (@NotNull @Positive on CreateStudioRequest/UpdateStudioRequest).
    @Column(name = "hourly_rate_cents")
    private Integer hourlyRateCents;

    /** How many people the cube is made for; null = not stated. */
    @Column
    private Integer capacity;

    @Column(name = "size_sqm")
    private Integer sizeSqm;

    /** Public: shown on the studio page. */
    @Column(name = "house_rules", length = 2000)
    private String houseRules;

    /** Only for admins and customers with a confirmed booking (entrance, floor, where the lock is). */
    @Column(name = "access_instructions", length = 2000)
    private String accessInstructions;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @PrePersist
    public void prePersist() {
        this.createdAt = Instant.now();
    }
}

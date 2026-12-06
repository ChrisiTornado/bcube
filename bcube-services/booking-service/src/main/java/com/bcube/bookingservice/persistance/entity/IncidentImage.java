package com.bcube.bookingservice.persistance.entity;

import jakarta.persistence.*;
import lombok.*;

/** One photo of an incident (JPEG or PNG, scaled down by the client). */
@Entity
@Table(name = "incident_images")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
public class IncidentImage {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    @JoinColumn(name = "incident_id", nullable = false)
    private Incident incident;

    @Column(nullable = false)
    private int position;

    @Column(name = "content_type", nullable = false, length = 50)
    private String contentType;

    @Column(nullable = false)
    private byte[] data;

    public IncidentImage(String contentType, byte[] data) {
        this.contentType = contentType;
        this.data = data;
    }
}

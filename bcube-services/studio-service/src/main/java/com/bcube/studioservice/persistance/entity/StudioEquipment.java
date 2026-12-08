package com.bcube.studioservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

/** One piece of a cube's equipment, e.g. MICROPHONE "Neumann U87 Ai". */
@Entity
@Table(name = "studio_equipment")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class StudioEquipment {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "studio_id", nullable = false)
    private Long studioId;

    @Column(nullable = false)
    private int position;

    @Enumerated(EnumType.STRING)
    @Column(nullable = false, length = 30)
    private EquipmentCategory category;

    @Column(nullable = false, length = 100)
    private String name;
}

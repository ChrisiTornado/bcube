package com.bcube.studioservice.persistance.entity;

import jakarta.persistence.Column;
import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import lombok.AllArgsConstructor;
import lombok.Getter;
import lombok.NoArgsConstructor;

/** A lock of ours that is on no cube. A mounted lock is only {@link Studio#getSmartlockId()}. */
@Entity
@Table(name = "spare_locks")
@Getter
@NoArgsConstructor
@AllArgsConstructor
public class SpareLock {
    @Id
    @Column(name = "smartlock_id")
    private Long smartlockId;
}

package com.bcube.studioservice.persistance.repository;

import com.bcube.studioservice.persistance.entity.SpareLock;
import org.springframework.data.jpa.repository.JpaRepository;

public interface SpareLockRepository extends JpaRepository<SpareLock, Long> {
}

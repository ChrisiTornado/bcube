package com.bcube.userservice.persistance.repository;

import com.bcube.userservice.persistance.entity.AuditEventEntity;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;

public interface AuditEventRepository extends JpaRepository<AuditEventEntity, Long> {
    Page<AuditEventEntity> findAllByOrderByCreatedAtDescIdDesc(Pageable pageable);
}

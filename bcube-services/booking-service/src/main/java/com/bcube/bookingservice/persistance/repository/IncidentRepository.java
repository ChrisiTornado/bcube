package com.bcube.bookingservice.persistance.repository;

import com.bcube.bookingservice.persistance.entity.Incident;
import com.bcube.bookingservice.persistance.entity.IncidentStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface IncidentRepository extends JpaRepository<Incident, Long> {

    /** Newest first; null filters match everything. */
    @Query("""
            select i from Incident i
            where (:status is null or i.status = :status)
              and (:studioId is null or i.studioId = :studioId)
            order by i.createdAt desc
            """)
    Page<Incident> search(@Param("status") IncidentStatus status, @Param("studioId") Long studioId, Pageable pageable);

    long countByStatusNot(IncidentStatus status);

    java.util.List<Incident> findAllByUserIdOrderByCreatedAtAsc(Long userId);
}

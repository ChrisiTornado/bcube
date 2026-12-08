package com.bcube.accessservice.persistance.repository;

import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import java.time.Instant;

import com.bcube.accessservice.persistance.entity.AccessPermission;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.stereotype.Repository;

import java.util.List;
import java.util.Optional;

@Repository
public interface AccessRepository extends JpaRepository<AccessPermission, Long> {
    Optional<AccessPermission> findFirstByBookingIdOrderByIdDesc(Long bookingId);
    List<AccessPermission> findAllByBookingIdOrderByIdDesc(Long bookingId);

    /** The code currently valid for a booking (not revoked). */
    Optional<AccessPermission> findFirstByBookingIdAndRevokeRequestedAtIsNullOrderByIdDesc(Long bookingId);

    List<AccessPermission> findAllByBookingIdAndRevokeRequestedAtIsNull(Long bookingId);

    /** Codes still in a lock that should not be: revoked, or past their validity. */
    @Query("select p from AccessPermission p where p.nukiRemovedAt is null and p.nukiRemovalGivenUpAt is null and (p.revokeRequestedAt is not null or p.validUntil < :now)")
    List<AccessPermission> findAllToRemoveFromNuki(@Param("now") Instant now);

    /** Per lock: codes that still open it (not revoked, not expired). Rows: [smartlockId, count]. */
    @Query("select p.smartLockId, count(p) from AccessPermission p where p.revokeRequestedAt is null and p.validUntil > :now group by p.smartLockId")
    List<Object[]> countActiveCodesByLock(@Param("now") Instant now);

    /** Per lock: codes still to be removed from the lock (the cleanup job retries them). */
    @Query("select p.smartLockId, count(p) from AccessPermission p where p.nukiRemovedAt is null and p.nukiRemovalGivenUpAt is null and (p.revokeRequestedAt is not null or p.validUntil < :now) group by p.smartLockId")
    List<Object[]> countPendingRemovalsByLock(@Param("now") Instant now);

    /** Per lock: codes the cleanup gave up removing - they may still be on the lock. */
    @Query("select p.smartLockId, count(p) from AccessPermission p where p.nukiRemovalGivenUpAt is not null group by p.smartLockId")
    List<Object[]> countGivenUpRemovalsByLock();
}

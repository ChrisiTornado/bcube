package com.bcube.bookingservice.persistance.repository;

import org.springframework.transaction.annotation.Transactional;
import org.springframework.data.jpa.repository.Modifying;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;
import org.springframework.stereotype.Repository;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Collection;
import java.util.List;
import java.util.Optional;

@Repository
public interface BookingRepository extends JpaRepository<Booking, Long> {
    Optional<Booking> findById(Long id);

    List<Booking> findAllByStudioIdAndDate(Long studioId, LocalDate date);

    Page<Booking> findAllByUserId(Long userId, Pageable pageable);

    Page<Booking> findAllByUserIdAndStatusNotIn(Long userId, Collection<BookingStatus> statuses, Pageable pageable);

    Page<Booking> findAllByUserIdAndStudioIdAndStatusNotIn(Long userId, Long studioId, Collection<BookingStatus> statuses, Pageable pageable);

    List<Booking> findAllByUserIdOrderByStartTimeAsc(Long userId);

    List<Booking> findAllByStudioId(Long studioId);

    Page<Booking> findAllByStudioId(Long studioId, Pageable pageable);

    Page<Booking> findAllByUserIdAndStudioId(
            Long userId,
            Long studioId,
            Pageable pageable
    );

    List<Booking> findAllByStatusInAndDateLessThanEqual(
            Collection<BookingStatus> statuses,
            LocalDate date
    );

    boolean existsByUserIdAndStatusIn(Long userId, Collection<BookingStatus> statuses);

    List<Booking> findAllByStatusAndReminderSentAtIsNullAndStartTimeBetween(
            BookingStatus status,
            Instant from,
            Instant to
    );

    /** Bookings starting until {@code startsUntil} and not over at {@code now}, still without their code mail. */
    List<Booking> findAllByStatusAndCodeMailSentAtIsNullAndStartTimeLessThanEqualAndEndTimeAfter(
            BookingStatus status, Instant startsUntil, Instant now);

    /** Only this column, so a storno or check-in made meanwhile is never overwritten. */
    @Transactional
    @Modifying
    @Query("update Booking b set b.reminderSentAt = :now where b.id = :id")
    void markReminderSent(@Param("id") Long id, @Param("now") Instant now);

    /** See {@link #markReminderSent}. */
    @Transactional
    @Modifying
    @Query("update Booking b set b.codeMailSentAt = :now where b.id = :id")
    void markCodeMailSent(@Param("id") Long id, @Param("now") Instant now);

    /** Running bookings whose code has not been entered at the door yet. */
    List<Booking> findAllByStatusAndDoorEntryAtIsNullAndCheckedInAtIsNullAndStartTimeLessThanEqualAndEndTimeAfter(
            BookingStatus status, Instant startsUntil, Instant now);

    /** A user's bookings that may be waiting for their check-in or check-out. */
    List<Booking> findAllByUserIdAndStatusInAndStartTimeLessThanEqualAndEndTimeAfter(
            Long userId, Collection<BookingStatus> statuses, Instant startsUntil, Instant endsAfter);

    /** Over or cancelled, and no invoice asked for yet. */
    List<Booking> findAllByStatusInAndInvoicedAtIsNull(Collection<BookingStatus> statuses);

    @Transactional
    @Modifying
    @Query("update Booking b set b.doorEntryAt = :at where b.id = :id")
    void markDoorEntry(@Param("id") Long id, @Param("at") Instant at);

    @Transactional
    @Modifying
    @Query("update Booking b set b.invoicedAt = :now where b.id = :id")
    void markInvoiced(@Param("id") Long id, @Param("now") Instant now);

    /** The bookings of a cube in these statuses that overlap the range from {@code from} to {@code to}. */
    List<Booking> findAllByStudioIdAndStatusInAndStartTimeBeforeAndEndTimeAfter(
            Long studioId, Collection<BookingStatus> statuses, Instant to, Instant from);

    /** Unpaid bookings created before {@code cutoff}: their hold has run out. */
    List<Booking> findAllByStatusAndCreatedAtBefore(BookingStatus status, Instant cutoff);

    /**
     * Serialises new bookings of one cube until the transaction ends, so two requests for the same
     * time cannot both pass the overlap check (Postgres advisory lock, keyed by the cube's id).
     */
    @Query(value = "select 1 from (select pg_advisory_xact_lock(:studioId)) locked", nativeQuery = true)
    Integer lockStudioForBooking(@Param("studioId") long studioId);

    /**
     * Storno as compare-and-set: only if the booking is still in [from] and not checked in. A
     * check-in or a payment that came in meanwhile wins (0 rows), instead of being overwritten.
     */
    @org.springframework.data.jpa.repository.Modifying
    @org.springframework.transaction.annotation.Transactional
    @Query("update Booking b set b.status = :to where b.id = :id and b.status = :from and b.checkedInAt is null")
    int changeStatusIfUnchanged(@Param("id") Long id, @Param("from") com.bcube.bookingservice.persistance.entity.BookingStatus from,
                                @Param("to") com.bcube.bookingservice.persistance.entity.BookingStatus to);

    /** The door code is on the lock now (only these columns: nothing else of the booking is overwritten). */
    @org.springframework.data.jpa.repository.Modifying
    @org.springframework.transaction.annotation.Transactional
    @Query("update Booking b set b.accessPendingSince = null, b.accessAlertSentAt = null where b.id = :id")
    int clearAccessPending(@Param("id") Long id);

    @org.springframework.data.jpa.repository.Modifying
    @org.springframework.transaction.annotation.Transactional
    @Query("update Booking b set b.accessAlertSentAt = :at where b.id = :id")
    int markAccessAlertSent(@Param("id") Long id, @Param("at") java.time.Instant at);

    /** For check-in/out: one change at a time per booking. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select b from Booking b where b.id = :id")
    Optional<Booking> findByIdForUpdate(@Param("id") Long id);

    /** The booking of the same cube that ended last at or before {@code before} (who was there before). */
    Optional<Booking> findFirstByStudioIdAndEndTimeLessThanEqualAndStatusInOrderByEndTimeDesc(
            Long studioId, Instant before, Collection<BookingStatus> statuses);

    /** Confirmed bookings still waiting for their door code (see AccessCodeRetryService). */
    List<Booking> findAllByAccessPendingSinceIsNotNull();
}

package com.bcube.bookingservice.persistance.repository;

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

    /** For check-in/out: one change at a time per booking. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    @Query("select b from Booking b where b.id = :id")
    Optional<Booking> findByIdForUpdate(@Param("id") Long id);

    /** The booking of the same cube that ended last at or before {@code before} (who was there before). */
    Optional<Booking> findFirstByStudioIdAndEndTimeLessThanEqualAndStatusInOrderByEndTimeDesc(
            Long studioId, Instant before, Collection<BookingStatus> statuses);
}

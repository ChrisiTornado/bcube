package com.bcube.paymentservice.persistance.repository;

import com.bcube.paymentservice.persistance.entity.Payment;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import jakarta.persistence.LockModeType;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Lock;
import org.springframework.stereotype.Repository;

import java.util.Optional;

@Repository
public interface PaymentRepository extends JpaRepository<Payment, Long> {
    Optional<Payment> findFirstByBookingIdOrderByIdDesc(Long bookingId);

    /** Same, with a row lock held until the transaction ends: two refunds never run side by side. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Payment> findFirstForUpdateByBookingIdOrderByIdDesc(Long bookingId);
    Optional<Payment> findByStripePaymentIntentId(String stripePaymentIntentId);

    /** The webhook's lookup, locked like the refund's: a webhook and a cancel never run side by side. */
    @Lock(LockModeType.PESSIMISTIC_WRITE)
    Optional<Payment> findForUpdateByStripePaymentIntentId(String stripePaymentIntentId);
    Page<Payment> findAllByUserIdOrderByCreatedAtDesc(Long userId, Pageable pageable);

    java.util.List<Payment> findAllByUserIdOrderByCreatedAtAsc(Long userId);

    @org.springframework.data.jpa.repository.Query("select p.id from Payment p where p.status in :statuses"
            + " and p.stripePaymentIntentId is not null and p.createdAt > :since")
    java.util.List<Long> findOpenCardPaymentIds(java.util.Collection<com.bcube.paymentservice.persistance.entity.PaymentStatus> statuses,
                                                java.time.Instant since);
}

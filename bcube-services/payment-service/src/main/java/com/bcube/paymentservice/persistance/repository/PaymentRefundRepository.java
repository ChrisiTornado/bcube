package com.bcube.paymentservice.persistance.repository;

import com.bcube.paymentservice.persistance.entity.PaymentRefund;
import org.springframework.data.jpa.repository.JpaRepository;

import java.util.List;

public interface PaymentRefundRepository extends JpaRepository<PaymentRefund, Long> {
    List<PaymentRefund> findAllByPaymentIdOrderByIdAsc(Long paymentId);
}

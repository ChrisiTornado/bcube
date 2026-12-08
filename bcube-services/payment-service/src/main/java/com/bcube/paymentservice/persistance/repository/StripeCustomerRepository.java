package com.bcube.paymentservice.persistance.repository;

import com.bcube.paymentservice.persistance.entity.StripeCustomer;
import org.springframework.data.jpa.repository.JpaRepository;

public interface StripeCustomerRepository extends JpaRepository<StripeCustomer, Long> {
}

package com.bcube.paymentservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.time.Instant;

/** The user's Stripe customer, under which Stripe keeps the cards the user chose to save. */
@Entity
@Table(name = "stripe_customers")
@Data
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class StripeCustomer {
    @Id
    @Column(name = "user_id")
    private Long userId;

    @Column(name = "stripe_customer_id", nullable = false, unique = true)
    private String stripeCustomerId;

    @Column(name = "created_at", nullable = false)
    private Instant createdAt;
}

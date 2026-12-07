package com.bcube.paymentservice.persistance.entity;

import jakarta.persistence.*;
import lombok.*;

import java.time.Instant;

/** A refund of an invoiced payment, documented by a credit note (GS-…) that corrects the invoice. */
@Entity
@Table(name = "payment_refunds")
@Getter
@Setter
@NoArgsConstructor
@AllArgsConstructor
@Builder
public class PaymentRefund {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "payment_id", nullable = false)
    private Long paymentId;

    @Column(name = "amount_cents", nullable = false)
    private Integer amountCents;

    @Column(name = "stripe_refund_id")
    private String stripeRefundId;

    @Column(name = "credit_note_number", unique = true)
    private String creditNoteNumber;

    @Column(name = "issued_at", nullable = false)
    private Instant issuedAt;
}

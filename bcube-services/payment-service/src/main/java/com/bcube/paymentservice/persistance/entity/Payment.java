package com.bcube.paymentservice.persistance.entity;

import jakarta.persistence.*;
import lombok.AllArgsConstructor;
import lombok.Builder;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.math.BigDecimal;
import java.time.Instant;
import java.time.LocalDate;

@Entity
@Table(
        name = "payments"
)
@AllArgsConstructor
@NoArgsConstructor
@Data
@Builder
public class Payment {
    @Id
    @GeneratedValue(strategy = GenerationType.IDENTITY)
    private Long id;

    @Column(name = "booking_id", nullable = false)
    private Long bookingId;

    @Column(name = "user_id", nullable = false)
    private Long userId;

    @Column(name = "studio_id", nullable = false)
    private Long studioId;

    @Column(name = "hourly_rate_cents_snapshot", nullable = false)
    private Integer hourlyRateCentsSnapshot;

    @Column(name = "duration_hours", nullable = false)
    private BigDecimal durationHours;

    @Column(name = "base_amount_cents", nullable = false)
    private Integer baseAmountCents;

    @Column(name = "discount_amount_cents", nullable = false)
    private Integer discountAmountCents;

    @Column(name = "final_amount_cents", nullable = false)
    private Integer finalAmountCents;

    @Column(name = "currency", nullable = false)
    private String currency;

    @Enumerated(EnumType.STRING)
    @Column(name = "status", nullable = false)
    private PaymentStatus status;

    @Column(name = "stripe_payment_intent_id")
    private String stripePaymentIntentId;

    @Column(name = "stripe_setup_intent_id")
    private String stripeSetupIntentId;

    /** Set once the customer went to Stripe's hosted page; the intent ids follow from the session. */
    @Column(name = "stripe_checkout_session_id")
    private String stripeCheckoutSessionId;

    @Column(name = "stripe_refund_id")
    private String stripeRefundId;

    @Builder.Default
    @Column(name = "refunded_amount_cents", nullable = false)
    private Integer refundedAmountCents = 0;

    @Column(name = "voucher_id")
    private Long voucherId;

    @Column(name = "studio_name")
    private String studioName;

    @Column(name = "booking_date")
    private LocalDate bookingDate;

    // Assigned once, at the moment the payment first becomes SUCCEEDED/FREE (see
    // PaymentServiceImpl#assignInvoiceNumberIfNeeded) - null beforehand means no invoice exists yet.
    @Column(name = "invoice_number", unique = true)
    private String invoiceNumber;

    @Column(name = "invoice_issued_at")
    private Instant invoiceIssuedAt;

    /** The buyer as on the invoice, saved when it is issued (see PaymentServiceImpl#buyerOf). */
    @Column(name = "buyer_first_name")
    private String buyerFirstName;

    @Column(name = "buyer_last_name")
    private String buyerLastName;

    @Column(name = "buyer_email")
    private String buyerEmail;

    /** The buyer's address as of the invoice (null when the profile had none). */
    @Column(name = "buyer_street", length = 100)
    private String buyerStreet;

    @Column(name = "buyer_plz", length = 10)
    private String buyerPlz;

    @Column(name = "buyer_city", length = 60)
    private String buyerCity;

    @Column(name = "buyer_country", length = 60)
    private String buyerCountry;

    // How it was paid, for the invoice: "Apple Pay (Visa •••• 4242)", "Mastercard •••• 4444".
    @Column(name = "payment_method_label", length = 80)
    private String paymentMethodLabel;

    /** The company and VAT rate as of the invoice (JSON of InvoiceSeller): an issued invoice never changes. */
    @Column(name = "invoice_seller", columnDefinition = "TEXT")
    private String invoiceSeller;

    @Column(name = "created_at", nullable = false, updatable = false)
    private Instant createdAt;

    @Column(name = "updated_at", nullable = false)
    private Instant updatedAt;

    @PrePersist
    protected void onCreate() {
        Instant now = Instant.now();
        this.createdAt = now;
        this.updatedAt = now;
    }

    @PreUpdate
    protected void onUpdate() {
        this.updatedAt = Instant.now();
    }
}

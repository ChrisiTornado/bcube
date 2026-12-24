package com.bcube.paymentservice.service.impl;

import java.util.List;

import com.bcube.paymentservice.service.dto.response.CreditNoteResponse;

import com.bcube.paymentservice.persistance.repository.PaymentRefundRepository;

import com.bcube.paymentservice.persistance.entity.PaymentRefund;

import com.bcube.paymentservice.client.BookingClient;
import com.bcube.paymentservice.client.NotificationClient;
import com.bcube.paymentservice.client.UserClient;
import com.bcube.paymentservice.client.UserDto;
import com.bcube.paymentservice.exception.PaymentNotFoundException;
import com.bcube.paymentservice.persistance.entity.Payment;
import com.bcube.paymentservice.persistance.entity.PaymentStatus;
import com.bcube.paymentservice.persistance.entity.Voucher;
import com.bcube.paymentservice.persistance.repository.PaymentRepository;
import com.bcube.paymentservice.persistance.repository.VoucherRedemptionRepository;
import com.bcube.security.RequestingUser;
import com.bcube.paymentservice.service.PaymentService;
import com.bcube.paymentservice.service.dto.request.CreatePaymentIntentRequest;
import com.bcube.paymentservice.service.dto.request.RefundRequest;
import com.bcube.paymentservice.service.dto.response.PaymentResponse;
import com.bcube.paymentservice.service.invoice.InvoicePdfService;
import com.bcube.paymentservice.service.stripe.StripeService;
import com.bcube.paymentservice.service.voucher.VoucherService;
import com.bcube.paymentservice.persistance.entity.RedemptionStatus;
import com.bcube.paymentservice.persistance.entity.VoucherRedemption;
import tools.jackson.databind.ObjectMapper;
import com.stripe.model.Event;
import com.stripe.model.PaymentIntent;
import com.stripe.model.Refund;
import com.stripe.model.SetupIntent;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.Pageable;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.math.BigDecimal;
import java.math.RoundingMode;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Locale;
import java.util.Map;

@Slf4j
@Service
@RequiredArgsConstructor
public class PaymentServiceImpl implements PaymentService {

    private final PaymentRepository paymentRepository;
    private final StripeService stripeService;
    private final BookingClient bookingClient;
    private final NotificationClient notificationClient;
    private final UserClient userClient;
    private final InvoicePdfService invoicePdfService;
    private final VoucherService voucherService;
    private final VoucherRedemptionRepository voucherRedemptionRepository;
    private final ObjectMapper objectMapper;
    private final PaymentRefundRepository refundRepository;

    private static final DateTimeFormatter EMAIL_DATE_FMT = DateTimeFormatter.ofPattern("dd. MMMM yyyy", Locale.GERMAN);

    private String formatAmount(int cents) {
        return String.format(Locale.GERMANY, "€ %,.2f", cents / 100.0);
    }

    @Override
    @Transactional
    public PaymentResponse createPaymentIntent(CreatePaymentIntentRequest request) {
        // One payment per booking: a second one could carry another price.
        if (paymentRepository.findFirstByBookingIdOrderByIdDesc(request.getBookingId()).isPresent()) {
            throw new IllegalArgumentException("Für diese Buchung gibt es bereits eine Zahlung");
        }
        int baseAmountCents = BigDecimal.valueOf(request.getHourlyRateCents())
                .multiply(request.getDurationHours())
                .setScale(0, RoundingMode.HALF_UP)
                .intValueExact();

        int discountAmountCents = 0;
        Voucher voucher = null;
        VoucherService.RedeemResult redemption = null;

        if (request.getVoucherCode() != null && !request.getVoucherCode().isBlank()) {
            redemption = voucherService.redeem(
                    request.getVoucherCode(), request.getUserId(), request.getBookingId(),
                    request.getHourlyRateCents(), baseAmountCents, request.getDurationHours()
            );
            voucher = redemption.voucher();
            discountAmountCents = redemption.discountAmountCents();
        }

        int finalAmountCents = baseAmountCents - discountAmountCents;

        Payment payment = Payment.builder()
                .bookingId(request.getBookingId())
                .userId(request.getUserId())
                .studioId(request.getStudioId())
                .hourlyRateCentsSnapshot(request.getHourlyRateCents())
                .durationHours(request.getDurationHours())
                .baseAmountCents(baseAmountCents)
                .discountAmountCents(discountAmountCents)
                .finalAmountCents(finalAmountCents)
                .currency(request.getCurrency())
                .studioName(request.getStudioName())
                .bookingDate(request.getBookingDate())
                .voucherId(voucher != null ? voucher.getId() : null)
                .build();

        String clientSecret = null;

        if (finalAmountCents > 0) {
            PaymentIntent intent = stripeService.createPaymentIntent(
                    finalAmountCents,
                    request.getCurrency(),
                    Map.of(
                            "bookingId", String.valueOf(request.getBookingId()),
                            "userId", String.valueOf(request.getUserId())
                    )
            );
            payment.setStatus(PaymentStatus.REQUIRES_PAYMENT);
            payment.setStripePaymentIntentId(intent.getId());
            clientSecret = intent.getClientSecret();
        } else if (voucher != null && voucher.isRequiresCardVerification()) {
            // FREE = zero charge, not zero Stripe contact: a requiresCardVerification voucher
            // (welcome voucher) still needs its card fingerprinted before access is granted.
            SetupIntent setupIntent = stripeService.createSetupIntent(
                    Map.of(
                            "bookingId", String.valueOf(request.getBookingId()),
                            "userId", String.valueOf(request.getUserId())
                    )
            );
            payment.setStatus(PaymentStatus.REQUIRES_CARD_VERIFICATION);
            payment.setStripeSetupIntentId(setupIntent.getId());
            clientSecret = setupIntent.getClientSecret();
        } else {
            payment.setStatus(PaymentStatus.FREE);
        }

        Payment saved = paymentRepository.save(payment);

        if (redemption != null) {
            redemption.redemption().setPaymentId(saved.getId());
            voucherRedemptionRepository.save(redemption.redemption());
        }

        return toResponse(saved, clientSecret);
    }

    @Override
    public PaymentResponse getById(Long id, RequestingUser requester) {
        Payment payment = paymentRepository.findById(id)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());
        return toResponse(payment, null);
    }

    @Override
    public PaymentResponse getByBookingId(Long bookingId, RequestingUser requester) {
        Payment payment = paymentRepository.findFirstByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());
        return toResponse(payment, null);
    }

    @Override
    public Page<PaymentResponse> getByUserId(Long userId, Pageable pageable, RequestingUser requester) {
        requester.requireSelfOrAdmin(userId);
        return paymentRepository.findAllByUserIdOrderByCreatedAtDesc(userId, pageable)
                .map(payment -> toResponse(payment, null));
    }

    @Override
    @Transactional
    public PaymentResponse refund(Long bookingId, RefundRequest request) {
        Payment payment = paymentRepository.findFirstForUpdateByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));

        if (payment.getStatus() == PaymentStatus.FREE) {
            return toResponse(payment, null);
        }
        if (payment.getStatus() == PaymentStatus.REFUNDED) {
            throw new IllegalStateException("Diese Zahlung wurde bereits vollständig erstattet");
        }
        if (payment.getStatus() != PaymentStatus.SUCCEEDED && payment.getStatus() != PaymentStatus.PARTIALLY_REFUNDED) {
            throw new IllegalStateException("Diese Zahlung ist nicht abgeschlossen und kann nicht erstattet werden");
        }

        int alreadyRefunded = payment.getRefundedAmountCents() == null ? 0 : payment.getRefundedAmountCents();
        int remaining = payment.getFinalAmountCents() - alreadyRefunded;
        if (remaining <= 0) {
            throw new IllegalStateException("Diese Zahlung wurde bereits vollständig erstattet");
        }

        int requested = BigDecimal.valueOf(payment.getFinalAmountCents())
                .multiply(BigDecimal.valueOf(request.getRefundPercentage()))
                .divide(BigDecimal.valueOf(100), 0, RoundingMode.HALF_UP)
                .intValueExact();
        int refundAmountCents = Math.min(requested, remaining);

        // The key makes a retried call (same payment, same amount already refunded) a no-op at Stripe.
        Refund refund = stripeService.createRefund(
                payment.getStripePaymentIntentId(),
                refundAmountCents,
                "refund-" + payment.getId() + "-" + alreadyRefunded
        );

        int totalRefunded = alreadyRefunded + refundAmountCents;
        payment.setStripeRefundId(refund.getId());
        payment.setRefundedAmountCents(totalRefunded);
        payment.setStatus(totalRefunded >= payment.getFinalAmountCents()
                ? PaymentStatus.REFUNDED
                : PaymentStatus.PARTIALLY_REFUNDED);

        Payment saved = paymentRepository.save(payment);
        issueCreditNoteIfInvoiced(saved, refundAmountCents, refund.getId());
        notificationClient.sendRefundProcessed(saved.getUserId(), saved.getStudioName(), formatAmount(refundAmountCents));
        return toResponse(saved, null);
    }

    /**
     * The booking will not happen (its hold expired, it was left in the payment step, or creating
     * it failed): stops the payment at Stripe and gives the voucher back. A payment that already
     * went through is left to the webhook, which refunds it because the booking no longer waits.
     */
    @Override
    @Transactional
    public void cancel(Long bookingId) {
        Payment payment = paymentRepository.findFirstForUpdateByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));

        switch (payment.getStatus()) {
            case REQUIRES_PAYMENT -> {
                if (payment.getStripeCheckoutSessionId() != null
                        && !stripeService.expireCheckout(payment.getStripeCheckoutSessionId())) {
                    return;
                }
                if (payment.getStripePaymentIntentId() != null
                        && !stripeService.cancelPaymentIntent(payment.getStripePaymentIntentId())) {
                    return;
                }
            }
            case REQUIRES_CARD_VERIFICATION -> {
                if (payment.getStripeCheckoutSessionId() != null) {
                    stripeService.expireCheckout(payment.getStripeCheckoutSessionId());
                }
                stripeService.cancelSetupIntent(payment.getStripeSetupIntentId());
            }
            case FREE, PENDING -> { }
            default -> { return; }
        }
        payment.setStatus(PaymentStatus.CANCELLED);
        paymentRepository.save(payment);
        releaseVoucher(payment);
    }

    private void releaseVoucher(Payment payment) {
        if (payment.getVoucherId() == null) {
            return;
        }
        voucherRedemptionRepository.findFirstByPaymentIdOrderByIdDesc(payment.getId())
                .ifPresent(voucherService::release);
    }

    /** A refused card is not an error of the whole transaction: its outcome must be saved. */
    @Override
    @Transactional(noRollbackFor = IllegalArgumentException.class)
    public void confirmCardVerification(Long bookingId, RequestingUser requester) {
        Payment payment = paymentRepository.findFirstByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());

        if (payment.getStatus() != PaymentStatus.REQUIRES_CARD_VERIFICATION) {
            // Already finalized (duplicate confirm call) - avoid double-processing.
            return;
        }

        // Checked on Stripe's page: the session knows its card check.
        if (payment.getStripeCheckoutSessionId() != null) {
            String setupIntentId = stripeService.checkout(payment.getStripeCheckoutSessionId()).setupIntentId();
            if (setupIntentId == null) {
                throw new IllegalArgumentException("Die Kartenprüfung ist nicht abgeschlossen");
            }
            payment.setStripeSetupIntentId(setupIntentId);
        }

        String fingerprint = stripeService.getSetupIntentCardFingerprint(payment.getStripeSetupIntentId());

        VoucherRedemption redemption = voucherRedemptionRepository.findFirstByPaymentIdOrderByIdDesc(payment.getId())
                .orElseThrow(() -> new IllegalStateException("Gutschein-Einlösung nicht gefunden"));

        boolean cardAlreadyUsedForThisVoucher = voucherRedemptionRepository
                .existsByVoucherIdAndCardFingerprint(redemption.getVoucherId(), fingerprint);

        if (cardAlreadyUsedForThisVoucher) {
            // Give the redemption back - the failed attempt shouldn't consume the user's
            // one-per-user allowance (they may try with their own card).
            voucherService.release(redemption);
            payment.setStatus(PaymentStatus.FAILED);
            paymentRepository.save(payment);
            bookingClient.updatePaymentStatus(bookingId, "FAILED");
            throw new IllegalArgumentException("Diese Karte wurde für diesen Gutschein bereits verwendet");
        }

        redemption.setCardFingerprint(fingerprint);
        redemption.setStatus(RedemptionStatus.REDEEMED);
        voucherRedemptionRepository.save(redemption);

        if (!bookingClient.updatePaymentStatus(bookingId, "SUCCEEDED")) {
            // The hold ran out meanwhile (or the door code could not be created).
            voucherService.release(redemption);
            payment.setStatus(PaymentStatus.CANCELLED);
            paymentRepository.save(payment);
            throw new IllegalArgumentException("Die Reservierung ist abgelaufen. Bitte buche erneut.");
        }

        payment.setStatus(PaymentStatus.FREE);
        paymentRepository.save(payment);
    }

    @Override
    @Transactional
    public void handleWebhookEvent(String payload, String sigHeader) {
        Event event = stripeService.constructWebhookEvent(payload, sigHeader);

        switch (event.getType()) {
            case "payment_intent.succeeded" -> {
                String intentId = extractPaymentIntentId(payload);
                adoptCheckoutIntent(payload, intentId);
                handlePaymentSucceeded(intentId);
            }
            // A declined card ends nothing: the customer may try another card while the booking
            // holds its time; an unpaid booking expires in booking-service.
            case "payment_intent.payment_failed" -> log.info("Zahlung abgelehnt (PaymentIntent {})", extractPaymentIntentId(payload));
            default -> log.debug("Ignoring unhandled Stripe event type: {}", event.getType());
        }
    }

    @Override
    @Transactional
    public void syncWithStripe(Long bookingId, RequestingUser requester) {
        Payment payment = paymentRepository.findFirstByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());
        confirmIfPaidAtStripe(payment);
    }

    @Override
    @Transactional
    public void syncWithStripe(Long paymentId) {
        paymentRepository.findById(paymentId).ifPresent(this::confirmIfPaidAtStripe);
    }

    @Override
    public java.util.List<Long> openCardPaymentIds(Instant since) {
        return paymentRepository.findOpenCardPaymentIds(java.util.List.of(PaymentStatus.REQUIRES_PAYMENT, PaymentStatus.FAILED), since);
    }

    /** Stripe says paid: the same as the webhook (which then finds it done, and vice versa). */
    private void confirmIfPaidAtStripe(Payment payment) {
        String intentId = payment.getStripePaymentIntentId();
        boolean open = payment.getStatus() == PaymentStatus.REQUIRES_PAYMENT || payment.getStatus() == PaymentStatus.FAILED;
        if (!open) {
            return;
        }
        if (intentId == null) {
            // Paid on Stripe's page: the session names the PaymentIntent it created.
            if (payment.getStripeCheckoutSessionId() == null) {
                return;
            }
            StripeService.CheckoutState session = stripeService.checkout(payment.getStripeCheckoutSessionId());
            if ("paid".equals(session.paymentStatus()) && session.paymentIntentId() != null) {
                paymentRepository.adoptPaymentIntent(payment.getId(), session.paymentIntentId());
                handlePaymentSucceeded(session.paymentIntentId());
            }
            return;
        }
        if ("succeeded".equals(stripeService.paymentIntentStatus(intentId))) {
            handlePaymentSucceeded(intentId);
        }
    }

    /**
     * Confirms the booking; if it no longer waits for this payment (hold expired, cancelled, door
     * code impossible), the payment is refunded in full and the voucher given back.
     */
    private void handlePaymentSucceeded(String paymentIntentId) {
        Payment payment = paymentRepository.findForUpdateByStripePaymentIntentId(paymentIntentId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung für PaymentIntent " + paymentIntentId + " nicht gefunden"));

        // FAILED: set by the decline handling of earlier versions; the payment may still succeed.
        if (payment.getStatus() != PaymentStatus.REQUIRES_PAYMENT && payment.getStatus() != PaymentStatus.FAILED) {
            return; // Already processed (Stripe redelivers events).
        }

        String date = payment.getBookingDate() != null ? EMAIL_DATE_FMT.format(payment.getBookingDate()) : "";
        if (bookingClient.updatePaymentStatus(payment.getBookingId(), "SUCCEEDED")) {
            payment.setStatus(PaymentStatus.SUCCEEDED);
            payment.setPaymentMethodLabel(stripeService.describePaymentMethod(paymentIntentId));
            paymentRepository.save(payment);
            // The receipt only: the invoice follows after the check-out (issueInvoice).
            notificationClient.sendPaymentSucceeded(payment.getUserId(), payment.getStudioName(), date, formatAmount(payment.getFinalAmountCents()),
                    null, null);
            return;
        }

        Refund refund = stripeService.createRefund(paymentIntentId, payment.getFinalAmountCents(), "refund-unconfirmed-" + payment.getId());
        payment.setStripeRefundId(refund.getId());
        payment.setRefundedAmountCents(payment.getFinalAmountCents());
        payment.setStatus(PaymentStatus.REFUNDED);
        paymentRepository.save(payment);
        releaseVoucher(payment);
        log.warn("Zahlung für Buchung {} kam an, als die Buchung nicht mehr darauf wartete - voll erstattet", payment.getBookingId());
        notificationClient.sendRefundProcessed(payment.getUserId(), payment.getStudioName(), formatAmount(payment.getFinalAmountCents()));
    }

    /**
     * The booking is settled (checked out, over, or cancelled): issues the invoice for what was paid
     * and mails it, with a credit note for anything already refunded. Nothing when nothing was kept.
     * Idempotent.
     */
    @Override
    @Transactional
    public void issueInvoice(Long bookingId) {
        Payment payment = paymentRepository.findFirstForUpdateByBookingIdOrderByIdDesc(bookingId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        if (payment.getInvoiceNumber() != null || !isBillable(payment)) {
            return;
        }
        assignInvoiceNumberIfNeeded(payment);
        paymentRepository.save(payment);
        if (payment.getRefundedAmountCents() != null) {
            issueCreditNoteIfInvoiced(payment, payment.getRefundedAmountCents(), payment.getStripeRefundId());
        }
        String date = payment.getBookingDate() != null ? EMAIL_DATE_FMT.format(payment.getBookingDate()) : "";
        notificationClient.sendInvoice(payment.getUserId(), payment.getStudioName(), date,
                formatAmount(payment.getFinalAmountCents()), payment.getInvoiceNumber(), invoiceForMail(payment));
    }

    /** Money was paid and not all of it went back, or a voucher covered it after a card check. */
    private boolean isBillable(Payment payment) {
        return payment.getStatus() == PaymentStatus.SUCCEEDED
                || payment.getStatus() == PaymentStatus.PARTIALLY_REFUNDED
                || (payment.getStatus() == PaymentStatus.FREE && payment.getStripeSetupIntentId() != null);
    }

    /** Assigns a stable, sequential invoice number the first time a payment becomes
     *  billable (SUCCEEDED or voucher-covered FREE) - a no-op on any later re-entry
     *  (e.g. a redelivered webhook), so the number and its issue date never change. */
    private void assignInvoiceNumberIfNeeded(Payment payment) {
        if (payment.getInvoiceNumber() != null) {
            return;
        }
        Instant issuedAt = Instant.now();
        int year = issuedAt.atZone(ZoneId.of("Europe/Vienna")).getYear();
        payment.setInvoiceIssuedAt(issuedAt);
        payment.setInvoiceSeller(invoicePdfService.sellerSnapshot());
        payment.setInvoiceNumber(String.format("RE-%d-%06d", year, payment.getId()));
        snapshotBuyer(payment); // the invoice keeps the buyer as of today
    }

    /**
     * A refund of an invoiced payment corrects the invoice: a credit note with its own sequential
     * number (GS-year-id). Payments refunded before an invoice was issued need none.
     */
    private void issueCreditNoteIfInvoiced(Payment payment, int amountCents, String stripeRefundId) {
        if (payment.getInvoiceNumber() == null || amountCents <= 0) {
            return;
        }
        Instant issuedAt = Instant.now();
        PaymentRefund refund = refundRepository.save(PaymentRefund.builder()
                .paymentId(payment.getId())
                .amountCents(amountCents)
                .stripeRefundId(stripeRefundId)
                .issuedAt(issuedAt)
                .build());
        int year = issuedAt.atZone(ZoneId.of("Europe/Vienna")).getYear();
        refund.setCreditNoteNumber(String.format("GS-%d-%06d", year, refund.getId()));
        refundRepository.save(refund);
    }

    @Override
    public byte[] generateCreditNotePdf(Long paymentId, Long creditNoteId, RequestingUser requester, String bearerToken) {
        Payment payment = paymentRepository.findById(paymentId)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());
        PaymentRefund refund = refundRepository.findById(creditNoteId)
                .filter(r -> r.getPaymentId().equals(paymentId) && r.getCreditNoteNumber() != null)
                .orElseThrow(() -> new PaymentNotFoundException("Gutschrift nicht gefunden"));

        return invoicePdfService.generateCreditNote(payment, refund, buyerOf(payment));
    }

    @Override
    public byte[] generateInvoicePdf(Long id, RequestingUser requester, String bearerToken) {
        Payment payment = paymentRepository.findById(id)
                .orElseThrow(() -> new PaymentNotFoundException("Zahlung nicht gefunden"));
        requester.requireSelfOrAdmin(payment.getUserId());

        if (payment.getInvoiceNumber() == null) {
            throw new IllegalStateException("Für diese Zahlung liegt noch keine Rechnung vor");
        }

        return invoicePdfService.generate(payment, buyerOf(payment));
    }

    /**
     * The buyer as saved with the invoice. Invoices issued before the snapshot existed (or while
     * user-service was unreachable) get it now, once; without any data the PDF shows the customer
     * number only.
     */
    @Override
    @Transactional
    public void keepBuyerForInvoices(Long userId) {
        for (Payment payment : paymentRepository.findAllByUserIdOrderByCreatedAtAsc(userId)) {
            // Also the ones still waiting for their invoice: the account is gone by then.
            if ((payment.getInvoiceNumber() != null || isBillable(payment)) && !hasBuyerSnapshot(payment) && snapshotBuyer(payment)) {
                paymentRepository.save(payment);
            }
        }
    }

    /** The invoice PDF for the receipt mail; null if it cannot be made (the mail goes out anyway). */
    private byte[] invoiceForMail(Payment payment) {
        if (payment.getInvoiceNumber() == null) {
            return null;
        }
        try {
            return invoicePdfService.generate(payment, buyerOf(payment));
        } catch (RuntimeException e) {
            log.warn("Rechnung {} nicht an die Mail gehängt: {}", payment.getInvoiceNumber(), e.getMessage());
            return null;
        }
    }

    private UserDto buyerOf(Payment payment) {
        if (!hasBuyerSnapshot(payment) && snapshotBuyer(payment)) {
            paymentRepository.save(payment);
        }
        return new UserDto(payment.getUserId(), payment.getBuyerEmail(), null, payment.getBuyerFirstName(), payment.getBuyerLastName(),
                payment.getBuyerStreet(), payment.getBuyerPlz(), payment.getBuyerCity(), payment.getBuyerCountry());
    }

    private static boolean hasBuyerSnapshot(Payment payment) {
        return payment.getBuyerEmail() != null || payment.getBuyerFirstName() != null || payment.getBuyerLastName() != null;
    }

    /** Saves the buyer's current name/email on the payment; false if they could not be read. */
    private boolean snapshotBuyer(Payment payment) {
        UserDto user = userClient.findUser(payment.getUserId());
        if (user == null) {
            return false;
        }
        payment.setBuyerFirstName(user.getFirstName());
        payment.setBuyerLastName(user.getLastName());
        payment.setBuyerEmail(user.getEmail());
        if (user.hasAddress()) {
            payment.setBuyerStreet(user.getStreet());
            payment.setBuyerPlz(user.getPlz());
            payment.setBuyerCity(user.getCity());
            payment.setBuyerCountry(user.getCountry());
        }
        return true;
    }

    /** A webhook for an intent made by Stripe's page arrives before we know it: found by its booking. */
    private void adoptCheckoutIntent(String payload, String intentId) {
        long bookingId;
        try {
            bookingId = objectMapper.readTree(payload).path("data").path("object").path("metadata").path("bookingId").asLong(0);
        } catch (Exception e) {
            throw new IllegalArgumentException("Konnte Stripe-Ereignisdaten nicht lesen", e);
        }
        if (bookingId == 0) {
            return;
        }
        paymentRepository.findFirstByBookingIdOrderByIdDesc(bookingId)
                .filter(payment -> payment.getStripeCheckoutSessionId() != null && payment.getStripePaymentIntentId() == null)
                .ifPresent(payment -> paymentRepository.adoptPaymentIntent(payment.getId(), intentId));
    }

    /**
     * Reads the PaymentIntent id directly from the raw webhook JSON instead of Stripe SDK's
     * typed deserializer (event.getDataObjectDeserializer()), which can silently return empty
     * when the account's API version is newer than what the pinned stripe-java version's object
     * models expect - a documented SDK limitation, not a bug on our side. We only ever need the
     * id here to look up our own Payment row, so this sidesteps the version-skew failure mode.
     */
    private String extractPaymentIntentId(String payload) {
        try {
            return objectMapper.readTree(payload).path("data").path("object").path("id").asText();
        } catch (Exception e) {
            throw new IllegalArgumentException("Konnte Stripe-Ereignisdaten nicht lesen", e);
        }
    }

    private PaymentResponse toResponse(Payment payment, String clientSecret) {
        List<CreditNoteResponse> creditNotes = payment.getId() == null ? List.of() : refundRepository.findAllByPaymentIdOrderByIdAsc(payment.getId()).stream()
                .filter(r -> r.getCreditNoteNumber() != null)
                .map(r -> new CreditNoteResponse(r.getId(), r.getCreditNoteNumber(), r.getAmountCents(), r.getIssuedAt()))
                .toList();
        return new PaymentResponse(
                payment.getId(),
                payment.getBookingId(),
                payment.getUserId(),
                payment.getStudioId(),
                payment.getHourlyRateCentsSnapshot(),
                payment.getDurationHours(),
                payment.getBaseAmountCents(),
                payment.getDiscountAmountCents(),
                payment.getFinalAmountCents(),
                payment.getCurrency(),
                payment.getStatus(),
                clientSecret,
                payment.getRefundedAmountCents(),
                payment.getStudioName(),
                payment.getBookingDate(),
                payment.getCreatedAt(),
                payment.getInvoiceNumber(),
                creditNotes
        );
    }
}

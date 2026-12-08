package com.bcube.paymentservice.service.impl;

import com.bcube.paymentservice.service.PaymentService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Component;

import java.time.Duration;
import java.time.Instant;

/**
 * Safety net for a lost webhook (or none, as locally without `stripe listen`): open card payments
 * of the last hours are checked at Stripe, and paid ones confirmed. Each in its own transaction.
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class OpenPaymentSync {
    static final Duration LOOK_BACK = Duration.ofHours(2);

    private final PaymentService paymentService;

    @Scheduled(fixedDelayString = "${payments.sync.delay-ms:60000}", initialDelayString = "${payments.sync.initial-delay-ms:30000}")
    public void syncOpenPayments() {
        for (Long id : paymentService.openCardPaymentIds(Instant.now().minus(LOOK_BACK))) {
            try {
                paymentService.syncWithStripe(id);
            } catch (RuntimeException e) {
                log.warn("Zahlung {} konnte nicht mit Stripe abgeglichen werden: {}", id, e.getMessage());
            }
        }
    }
}

package com.bcube.bookingservice.service;

import com.bcube.bookingservice.client.PaymentClient;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;

/**
 * An unpaid booking holds its time for {@link BookingRules#paymentHoldMinutes}. After that it
 * becomes FAILED (which frees the time) and payment-service stops the payment and gives a voucher
 * back. Should the payment still succeed, payment-service refunds it (the booking is no longer
 * waiting for it).
 */
@Service
@Slf4j
@RequiredArgsConstructor
public class UnpaidBookingExpiryService {

    private final BookingRepository bookingRepository;
    private final BookingService bookingService;
    private final PaymentClient paymentClient;
    private final BookingRules bookingRules;
    private final Clock bookingClock;

    @Scheduled(fixedDelayString = "${booking.unpaid.scheduler.delay-ms:60000}")
    public void expireUnpaidBookings() {
        Instant cutoff = Instant.now(bookingClock).minus(Duration.ofMinutes(bookingRules.paymentHoldMinutes()));
        for (Booking booking : bookingRepository.findAllByStatusAndCreatedAtBefore(BookingStatus.PENDING, cutoff)) {
            try {
                if (bookingService.expireUnpaidBooking(booking.getId())) {
                    paymentClient.cancelPayment(booking.getId());
                    log.info("Unbezahlte Buchung {} abgelaufen", booking.getId());
                }
            } catch (Exception e) {
                log.error("Ablauf der unbezahlten Buchung {} fehlgeschlagen: {}", booking.getId(), e.getMessage(), e);
            }
        }
    }
}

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
import java.time.Instant;
import java.util.List;

/**
 * Asks payment-service for the invoice once a booking is settled: after the check-out, after the
 * check-out window for whoever did not check out, and after a storno (for what is kept; payment-service
 * issues none when everything went back). Tried again until it works.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class InvoiceRequestService {
    private final BookingRepository bookingRepository;
    private final PaymentClient paymentClient;
    private final BookingRules bookingRules;
    private final Clock bookingClock;

    @Scheduled(fixedDelayString = "${booking.invoice.scheduler.delay-ms:60000}")
    public void requestDueInvoices() {
        Instant now = Instant.now(bookingClock);
        for (Booking booking : bookingRepository.findAllByStatusInAndInvoicedAtIsNull(
                List.of(BookingStatus.DONE, BookingStatus.CANCELLED))) {
            boolean stillOpen = booking.getStatus() == BookingStatus.DONE && booking.getCheckedOutAt() == null
                    && !now.isAfter(bookingRules.checkOutClosesAt(booking.getEndTime()));
            if (stillOpen) {
                continue;
            }
            try {
                paymentClient.issueInvoice(booking.getId());
                bookingRepository.markInvoiced(booking.getId(), now);
            } catch (Exception e) {
                log.error("Rechnung für Buchung {} noch nicht erstellt: {}", booking.getId(), e.getMessage());
            }
        }
    }
}

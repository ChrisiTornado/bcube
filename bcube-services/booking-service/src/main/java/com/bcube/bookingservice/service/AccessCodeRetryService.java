package com.bcube.bookingservice.service;

import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Instant;

/**
 * Paid bookings whose door code could not be put on the lock (Nuki briefly unreachable) stay
 * confirmed; this job tries again every two minutes until the code is there or the booking is over.
 * If it keeps failing, {@link BookingService#retryAccessCode} alerts the team once.
 */
@Service
@Slf4j
@RequiredArgsConstructor
public class AccessCodeRetryService {

    private final BookingRepository bookingRepository;
    private final BookingService bookingService;
    private final Clock bookingClock;

    @Scheduled(fixedDelayString = "${booking.access.retry.delay-ms:120000}")
    public void retryMissingAccessCodes() {
        Instant now = Instant.now(bookingClock);
        for (Booking booking : bookingRepository.findAllByAccessPendingSinceIsNotNull()) {
            try {
                bookingService.retryAccessCode(booking, now);
            } catch (Exception e) {
                log.error("Nachholen des Zutrittscodes für Buchung {} fehlgeschlagen: {}", booking.getId(), e.getMessage(), e);
            }
        }
    }
}

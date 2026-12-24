package com.bcube.bookingservice.service;

import com.bcube.bookingservice.client.AccessCodeClient;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Instant;

/**
 * Watches running bookings for the moment their code is entered at the door (the lock's log, via
 * access-service). From then on web and app ask the customer to check in.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class DoorEntryService {
    private final BookingRepository bookingRepository;
    private final AccessCodeClient accessCodeClient;
    private final Clock bookingClock;

    @Scheduled(fixedDelayString = "${booking.door-entry.scheduler.delay-ms:30000}")
    public void detectDoorEntries() {
        Instant now = Instant.now(bookingClock);
        for (Booking booking : bookingRepository
                .findAllByStatusAndDoorEntryAtIsNullAndCheckedInAtIsNullAndStartTimeLessThanEqualAndEndTimeAfter(
                        BookingStatus.CONFIRMED, now, now)) {
            try {
                Instant usedAt = accessCodeClient.getFirstEntry(booking.getId());
                if (usedAt != null) {
                    bookingRepository.markDoorEntry(booking.getId(), usedAt);
                    log.info("Buchung {}: Türcode eingegeben", booking.getId());
                }
            } catch (Exception e) {
                log.warn("Buchung {}: Türprotokoll nicht lesbar: {}", booking.getId(), e.getMessage());
            }
        }
    }
}

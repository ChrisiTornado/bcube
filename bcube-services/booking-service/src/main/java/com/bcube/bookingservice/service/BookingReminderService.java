package com.bcube.bookingservice.service;

import com.bcube.bookingservice.client.AccessCodeClient;
import com.bcube.bookingservice.client.NotificationClient;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.client.UserClient;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import com.bcube.bookingservice.service.dto.response.AccessCodeResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Locale;

/**
 * The two mails before a booking:
 * <ul>
 *   <li>The reminder, {@link BookingRules#emailReminderHoursBeforeStart} hours (24) before the
 *       start, only for bookings made earlier than that and unless turned off in the settings.</li>
 *   <li>The door code, {@link BookingRules#accessCodeMinutesBefore} minutes (60) before the start,
 *       or as soon as the code exists. Always sent: without it there is no way in by mail.</li>
 * </ul>
 * A mail is marked as sent only once it went out, so a failed one is tried again on the next run.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class BookingReminderService {
    private static final ZoneId DISPLAY_ZONE = ZoneId.of("Europe/Vienna");
    private static final DateTimeFormatter EMAIL_DATE_FMT = DateTimeFormatter
            .ofPattern("dd. MMMM yyyy", Locale.GERMAN)
            .withZone(DISPLAY_ZONE);
    private static final DateTimeFormatter EMAIL_TIME_FMT = DateTimeFormatter
            .ofPattern("HH:mm")
            .withZone(DISPLAY_ZONE);

    private final BookingRepository bookingRepository;
    private final UserClient userClient;
    private final StudioClient studioClient;
    private final AccessCodeClient accessCodeClient;
    private final NotificationClient notificationClient;
    private final Clock bookingClock;
    private final BookingRules bookingRules;

    @Scheduled(fixedDelayString = "${booking.reminder.scheduler.delay-ms:900000}")
    public void sendUpcomingBookingReminders() {
        Instant now = Instant.now(bookingClock);
        Duration lead = Duration.ofHours(bookingRules.emailReminderHoursBeforeStart());
        // Closer than the code mail: that one says everything, no reminder on top of it.
        Instant windowStart = now.plus(Duration.ofMinutes(bookingRules.accessCodeMinutesBefore()));

        List<Booking> candidates = bookingRepository.findAllByStatusAndReminderSentAtIsNullAndStartTimeBetween(
                BookingStatus.CONFIRMED, windowStart, now.plus(lead)
        );

        for (Booking booking : candidates) {
            try {
                // Booked at short notice: the confirmation just arrived, nothing to remind of.
                if (booking.getCreatedAt().isAfter(booking.getStartTime().minus(lead))) {
                    bookingRepository.markReminderSent(booking.getId(), now);
                    continue;
                }
                UserDto user = userClient.getUserByIdAsService(booking.getUserId());
                if (Boolean.FALSE.equals(user.getBookingReminders())) {
                    // Turned off in the settings: marked as handled, so it isn't checked again.
                    bookingRepository.markReminderSent(booking.getId(), now);
                    continue;
                }
                StudioDto studio = studioClient.getStudioById(booking.getStudioId());

                notificationClient.sendBookingReminder(
                        user.getEmail(), user.getFirstName(), studio.getName(), date(booking), time(booking));

                bookingRepository.markReminderSent(booking.getId(), now);
                log.info("Erinnerung für Buchung {} gesendet", booking.getId());
            } catch (Exception e) {
                log.error("Erinnerung für Buchung {} konnte nicht gesendet werden: {}", booking.getId(), e.getMessage(), e);
            }
        }
    }

    @Scheduled(fixedDelayString = "${booking.access-mail.scheduler.delay-ms:60000}")
    public void sendAccessCodeMails() {
        Instant now = Instant.now(bookingClock);
        List<Booking> candidates = bookingRepository.findAllByStatusAndCodeMailSentAtIsNullAndStartTimeLessThanEqualAndEndTimeAfter(
                BookingStatus.CONFIRMED, now.plus(Duration.ofMinutes(bookingRules.accessCodeMinutesBefore())), now
        );

        for (Booking booking : candidates) {
            // Not on the lock yet: AccessCodeRetryService is on it, the mail follows once it is.
            if (booking.getAccessPendingSince() != null) {
                continue;
            }
            try {
                AccessCodeResponse access = accessCodeClient.getAccessCode(booking.getId());
                if (access == null) {
                    continue;
                }
                UserDto user = userClient.getUserByIdAsService(booking.getUserId());
                StudioDto studio = studioClient.getStudioById(booking.getStudioId());

                notificationClient.sendBookingCode(
                        user.getEmail(), user.getFirstName(), studio.getName(), date(booking), time(booking),
                        access.getAccessCode(),
                        EMAIL_TIME_FMT.format(access.getValidFrom() == null
                                ? bookingRules.accessValidFrom(booking.getStartTime()) : access.getValidFrom()));

                bookingRepository.markCodeMailSent(booking.getId(), now);
                log.info("Türcode für Buchung {} gesendet", booking.getId());
            } catch (Exception e) {
                log.error("Türcode-Mail für Buchung {} konnte nicht gesendet werden: {}", booking.getId(), e.getMessage(), e);
            }
        }
    }

    private static String date(Booking booking) {
        return EMAIL_DATE_FMT.format(booking.getStartTime());
    }

    private static String time(Booking booking) {
        return EMAIL_TIME_FMT.format(booking.getStartTime()) + " bis " + EMAIL_TIME_FMT.format(booking.getEndTime()) + " Uhr";
    }
}

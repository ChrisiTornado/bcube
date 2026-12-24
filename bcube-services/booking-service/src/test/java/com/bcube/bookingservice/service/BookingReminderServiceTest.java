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
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class BookingReminderServiceTest {
    private static final Instant NOW = Instant.parse("2027-03-05T12:00:00Z");

    private final BookingRepository bookings = mock(BookingRepository.class);
    private final UserClient users = mock(UserClient.class);
    private final StudioClient studios = mock(StudioClient.class);
    private final AccessCodeClient codes = mock(AccessCodeClient.class);
    private final NotificationClient mails = mock(NotificationClient.class);

    private final BookingReminderService service = new BookingReminderService(
            bookings, users, studios, codes, mails, Clock.fixed(NOW, ZoneOffset.UTC), BookingRules.DEFAULTS);

    @BeforeEach
    void setUp() {
        UserDto user = mock(UserDto.class);
        // A mocked Boolean is false, which would mean "reminders turned off".
        when(user.getBookingReminders()).thenReturn(true);
        when(users.getUserByIdAsService(anyLong())).thenReturn(user);
        when(studios.getStudioById(anyLong())).thenReturn(mock(StudioDto.class));
        AccessCodeResponse code = mock(AccessCodeResponse.class);
        when(code.getAccessCode()).thenReturn("482913");
        when(codes.getAccessCode(1L)).thenReturn(code);
    }

    private static Booking booking(Duration untilStart, Duration bookedBeforeStart) {
        Instant start = NOW.plus(untilStart);
        return Booking.builder().id(1L).userId(2L).studioId(3L).status(BookingStatus.CONFIRMED)
                .startTime(start).endTime(start.plusSeconds(7200)).createdAt(start.minus(bookedBeforeStart)).build();
    }

    private void dayCandidate(Booking booking) {
        when(bookings.findAllByStatusAndReminderSentAtIsNullAndStartTimeBetween(any(), any(), any()))
                .thenReturn(List.of(booking));
    }

    private void codeCandidate(Booking booking) {
        when(bookings.findAllByStatusAndCodeMailSentAtIsNullAndStartTimeLessThanEqualAndEndTimeAfter(any(), any(), any()))
                .thenReturn(List.of(booking));
    }

    @Test
    void remindsOfABookingMadeMoreThanADayAhead() {
        dayCandidate(booking(Duration.ofHours(23), Duration.ofDays(3)));

        service.sendUpcomingBookingReminders();

        verify(mails).sendBookingReminder(any(), any(), any(), any(), any());
        verify(bookings).markReminderSent(1L, NOW);
    }

    @Test
    void noReminderForABookingMadeWithinTheLastDay() {
        dayCandidate(booking(Duration.ofHours(18), Duration.ofHours(18)));

        service.sendUpcomingBookingReminders();

        verifyNoInteractions(mails);
        verify(bookings).markReminderSent(1L, NOW);
    }

    @Test
    void aFailedReminderStaysDue() {
        dayCandidate(booking(Duration.ofHours(23), Duration.ofDays(3)));
        doThrow(new IllegalStateException("smtp")).when(mails).sendBookingReminder(any(), any(), any(), any(), any());

        service.sendUpcomingBookingReminders();

        verify(bookings, never()).markReminderSent(anyLong(), any());
    }

    @Test
    void mailsTheDoorCodeWithTheTimeItOpensFrom() {
        codeCandidate(booking(Duration.ofMinutes(60), Duration.ofDays(3)));

        service.sendAccessCodeMails();

        verify(mails).sendBookingCode(any(), any(), any(), any(), any(), eq("482913"), eq("14:00"));
        verify(bookings).markCodeMailSent(1L, NOW);
    }

    @Test
    void waitsWhileTheCodeIsNotOnTheLock() {
        Booking booking = booking(Duration.ofMinutes(30), Duration.ofDays(3));
        booking.setAccessPendingSince(NOW);
        codeCandidate(booking);

        service.sendAccessCodeMails();

        verifyNoInteractions(mails);
        verify(bookings, never()).markCodeMailSent(anyLong(), any());
    }

    @Test
    void aFailedCodeMailStaysDue() {
        codeCandidate(booking(Duration.ofMinutes(30), Duration.ofDays(3)));
        doThrow(new IllegalStateException("smtp")).when(mails)
                .sendBookingCode(any(), any(), any(), any(), any(), any(), any());

        service.sendAccessCodeMails();

        verify(bookings, never()).markCodeMailSent(anyLong(), any());
    }
}

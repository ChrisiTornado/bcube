package com.bcube.bookingservice.service.impl;

import com.bcube.bookingservice.client.AccessCodeClient;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.client.NotificationClient;
import com.bcube.bookingservice.client.PaymentClient;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.client.UserClient;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.service.IpAbuseGuardService;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.request.BookStudioRequest;
import com.bcube.security.RequestingUser;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;

import java.time.LocalDate;
import java.time.format.DateTimeFormatter;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class BookingServiceImplBookTest {

    private final BookingRepository bookingRepository = mock(BookingRepository.class);
    private final StudioClient studioClient = mock(StudioClient.class);
    private final IpAbuseGuardService ipAbuseGuardService = mock(IpAbuseGuardService.class);

    private final UserClient userClient = mock(UserClient.class);

    private final BookingServiceImpl bookingService = new BookingServiceImpl(
            bookingRepository, userClient, studioClient, mock(AccessCodeClient.class),
            mock(PaymentClient.class), mock(NotificationClient.class), ipAbuseGuardService, BookingRules.DEFAULTS, mock(com.bcube.security.AuditLog.class)
    );

    private static final RequestingUser OWNER = new RequestingUser(2L, false);

    /** Asks for smartlock 4 - which is not this studio's lock. */
    private static BookStudioRequest request() {
        return request(LocalDate.now().plusDays(3), "10:00", "12:00");
    }

    private static BookStudioRequest request(LocalDate date, String start, String end) {
        return new BookStudioRequest(2L, 3L, 4L, date.format(DateTimeFormatter.ofPattern("dd.MM.yyyy")), start, end, null);
    }

    private StudioDto studio(boolean active) {
        StudioDto studio = mock(StudioDto.class);
        when(studio.isActive()).thenReturn(active);
        when(studio.getSmartlockId()).thenReturn(77L);
        when(studioClient.getStudioById(3L)).thenReturn(studio);
        return studio;
    }

    @Test
    void anUnconfirmedAddressCannotBook() {
        studio(true);
        com.bcube.bookingservice.service.dto.Classes.UserDto user = mock(com.bcube.bookingservice.service.dto.Classes.UserDto.class);
        when(user.getEmailVerified()).thenReturn(false);
        when(userClient.getUserById(2L, "token")).thenReturn(user);

        assertThatThrownBy(() -> bookingService.bookTimeSlot(request(), "127.0.0.1", "token", OWNER))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class)
                .hasMessageContaining("Bitte bestätige zuerst deine E-Mail-Adresse");
        verify(bookingRepository, never()).save(any());
    }

    @Test
    void anInactiveCubeCannotBeBooked() {
        studio(false);

        assertThatThrownBy(() -> bookingService.bookTimeSlot(request(), "127.0.0.1", "token", OWNER))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Dieser Cube ist derzeit nicht buchbar");
        verify(bookingRepository, never()).save(any());
    }

    @Test
    void theBookingUsesTheStudiosOwnSmartlockNotTheOneInTheRequest() {
        StudioDto studio = studio(true);
        when(bookingRepository.findAllByStudioIdAndDate(anyLong(), any())).thenReturn(List.of());
        when(bookingRepository.save(any())).thenAnswer(call -> call.getArgument(0));

        bookingService.createBookingEntity(request(), studio);

        ArgumentCaptor<Booking> saved = ArgumentCaptor.forClass(Booking.class);
        verify(bookingRepository).save(saved.capture());
        assertThat(saved.getValue().getSmartlockId()).isEqualTo(77L);
    }

    @Test
    void startAndEndMustLieOnTheSlotGrid() {
        StudioDto studio = studio(true);

        assertThatThrownBy(() -> bookingService.createBookingEntity(request(LocalDate.now().plusDays(3), "10:10", "12:00"), studio))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Beginn und Ende müssen auf 15 Minuten genau liegen");
        verify(bookingRepository, never()).save(any());
    }

    @Test
    void anEmptyRangeIsRefused() {
        StudioDto studio = studio(true);

        assertThatThrownBy(() -> bookingService.createBookingEntity(request(LocalDate.now().plusDays(3), "10:00", "10:00"), studio))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Das Ende muss nach dem Beginn liegen");
    }

    @Test
    void bookingsBeyondTheHorizonAreRefused() {
        StudioDto studio = studio(true);

        assertThatThrownBy(() -> bookingService.createBookingEntity(request(LocalDate.now().plusMonths(12).plusDays(2), "10:00", "12:00"), studio))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Buchungen sind höchstens 12 Monate im Voraus möglich");
    }

    @Test
    void theRefundFollowsTheConfiguredRule() {
        BookingRules rules = new BookingRules(30, java.time.LocalTime.NOON, java.time.LocalTime.of(14, 0), 6, 48, 25, 10, 60, 3, 60, List.of(30, 15, 5), 24, 60, 15, 15, 12, 24, 60, 24);
        java.time.Instant now = java.time.Instant.parse("2026-12-01T10:00:00Z");

        assertThat(rules.refundPercent(now.plusSeconds(49 * 3600), now)).isEqualTo(100);
        assertThat(rules.refundPercent(now.plusSeconds(47 * 3600), now)).isEqualTo(25);
        assertThat(rules.isOnGrid(java.time.LocalTime.of(10, 30))).isTrue();
        assertThat(rules.isOnGrid(java.time.LocalTime.of(10, 15))).isFalse();
    }

    @Test
    void aBookingMustStartAtLeastTheLeadTimeAhead() {
        StudioDto studio = studio(true);
        java.time.ZonedDateTime soon = java.time.ZonedDateTime.now(java.time.ZoneId.of("Europe/Vienna")).plusMinutes(30);
        // Skip around midnight: the request carries one date for start and end.
        org.junit.jupiter.api.Assumptions.assumeTrue(soon.getHour() < 22 && soon.getHour() > 0);
        java.time.LocalTime start = soon.toLocalTime().withSecond(0).withNano(0)
                .withMinute(soon.getMinute() / 15 * 15).plusMinutes(15);

        assertThatThrownBy(() -> bookingService.createBookingEntity(request(soon.toLocalDate(),
                start.toString(), start.plusHours(1).toString()), studio))
                .hasMessage("Buchungen sind bis spätestens 60 Minuten vor Beginn möglich");
    }

    @Test
    void theOverlapCheckKeepsTheBreakFreeOnBothSides() {
        StudioDto studio = studio(true);
        when(bookingRepository.findAllByStudioIdAndStatusInAndStartTimeBeforeAndEndTimeAfter(anyLong(), any(), any(), any()))
                .thenReturn(List.of(Booking.builder().id(9L).build()));

        assertThatThrownBy(() -> bookingService.createBookingEntity(request(), studio))
                .hasMessage("Der gewählte Zeitraum überschneidet sich mit einer bestehenden Buchung oder der Pause von 15 Minuten davor oder danach");

        ArgumentCaptor<java.time.Instant> to = ArgumentCaptor.forClass(java.time.Instant.class);
        ArgumentCaptor<java.time.Instant> from = ArgumentCaptor.forClass(java.time.Instant.class);
        verify(bookingRepository).findAllByStudioIdAndStatusInAndStartTimeBeforeAndEndTimeAfter(eq(3L), any(), to.capture(), from.capture());
        // 10:00-12:00 Vienna: blocked by anything from 09:45 to 12:15.
        assertThat(java.time.Duration.between(from.getValue(), to.getValue())).isEqualTo(java.time.Duration.ofMinutes(150));
    }

    @Test
    void newBookingsOfACubeAreSerialised() {
        studio(true);
        when(bookingRepository.save(any())).thenAnswer(call -> call.getArgument(0));
        when(bookingRepository.findAllByStudioIdAndStatusInAndStartTimeBeforeAndEndTimeAfter(anyLong(), any(), any(), any()))
                .thenReturn(List.of(Booking.builder().id(9L).build()));

        assertThatThrownBy(() -> bookingService.bookTimeSlot(request(), "127.0.0.1", "token", OWNER));

        verify(bookingRepository).lockStudioForBooking(3L);
    }
}

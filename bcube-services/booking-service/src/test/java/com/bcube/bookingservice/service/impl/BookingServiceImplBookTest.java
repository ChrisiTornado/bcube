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

    private final BookingServiceImpl bookingService = new BookingServiceImpl(
            bookingRepository, mock(UserClient.class), studioClient, mock(AccessCodeClient.class),
            mock(PaymentClient.class), mock(NotificationClient.class), ipAbuseGuardService, BookingRules.DEFAULTS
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
        BookingRules rules = new BookingRules(30, java.time.LocalTime.NOON, java.time.LocalTime.of(14, 0), 6, 48, 25, 15, 60, 3, 60, List.of(30, 15, 5), 24);
        java.time.Instant now = java.time.Instant.parse("2026-12-01T10:00:00Z");

        assertThat(rules.refundPercent(now.plusSeconds(49 * 3600), now)).isEqualTo(100);
        assertThat(rules.refundPercent(now.plusSeconds(47 * 3600), now)).isEqualTo(25);
        assertThat(rules.isOnGrid(java.time.LocalTime.of(10, 30))).isTrue();
        assertThat(rules.isOnGrid(java.time.LocalTime.of(10, 15))).isFalse();
    }
}

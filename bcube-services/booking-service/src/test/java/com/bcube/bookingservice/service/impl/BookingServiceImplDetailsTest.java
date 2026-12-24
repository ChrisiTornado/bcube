package com.bcube.bookingservice.service.impl;

import com.bcube.bookingservice.client.*;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.service.IpAbuseGuardService;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import com.bcube.bookingservice.service.dto.response.AccessCodeResponse;
import com.bcube.bookingservice.service.dto.response.BookingDetailsResponse;
import com.bcube.security.RequestingUser;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.ArgumentMatchers.anyString;
import static org.mockito.Mockito.*;

/** The door code is the customer's from an hour before the start. */
class BookingServiceImplDetailsTest {
    private final BookingRepository bookingRepository = mock(BookingRepository.class);
    private final UserClient userClient = mock(UserClient.class);
    private final StudioClient studioClient = mock(StudioClient.class);
    private final AccessCodeClient accessCodeClient = mock(AccessCodeClient.class);

    private final BookingServiceImpl bookingService = new BookingServiceImpl(
            bookingRepository, userClient, studioClient, accessCodeClient, mock(PaymentClient.class),
            mock(NotificationClient.class), mock(IpAbuseGuardService.class), BookingRules.DEFAULTS, mock(com.bcube.security.AuditLog.class)
    );

    /** Days ahead: before the offline window (12 h), whenever the test runs. */
    private static final Instant START = Instant.now().plus(java.time.Duration.ofDays(3)).truncatedTo(java.time.temporal.ChronoUnit.MINUTES);

    private Booking booking() {
        return booking(START);
    }

    private Booking booking(Instant start) {
        Booking booking = Booking.builder().id(1L).userId(2L).studioId(3L).date(LocalDate.of(2026, 12, 10))
                .startTime(start).endTime(start.plusSeconds(7200)).status(BookingStatus.CONFIRMED).build();
        when(bookingRepository.findById(1L)).thenReturn(Optional.of(booking));
        when(userClient.getUserById(anyLong(), anyString())).thenReturn(mock(UserDto.class));
        when(studioClient.getStudioById(anyLong())).thenReturn(mock(StudioDto.class));
        AccessCodeResponse code = mock(AccessCodeResponse.class);
        when(code.getAccessCode()).thenReturn("482913");
        when(accessCodeClient.getAccessCode(1L)).thenReturn(code);
        return booking;
    }

    @Test
    void anHourBeforeTheStartTheCustomerSeesTheCodeWithoutCheckIn() {
        booking(Instant.now().plus(java.time.Duration.ofMinutes(59)));

        BookingDetailsResponse details = bookingService.getBookingById(1L, "t", new RequestingUser(2L, false));

        assertThat(details.getAccessCode()).isEqualTo("482913");
        assertThat(details.getOfflineAccessCode()).isNull();
    }

    @Test
    void theCustomerSeesNoCodeDaysBeforeButWhenItComes() {
        booking();

        BookingDetailsResponse details = bookingService.getBookingById(1L, "t", new RequestingUser(2L, false));

        assertThat(details.getAccessCode()).isNull();
        assertThat(details.getCheckInOpensAt()).isEqualTo(START);
        assertThat(details.getAccessCodeVisibleFrom()).isEqualTo(START.minusSeconds(60 * 60));
        verify(accessCodeClient, never()).getAccessCode(anyLong());
    }

    @Test
    void shortlyBeforeTheStartTheAppGetsTheCodeToKeepButNotToShow() {
        booking(Instant.now().plus(java.time.Duration.ofHours(2)));

        BookingDetailsResponse details = bookingService.getBookingById(1L, "t", new RequestingUser(2L, false));

        assertThat(details.getAccessCode()).isNull();
        assertThat(details.getOfflineAccessCode()).isEqualTo("482913");
    }

    @Test
    void afterTheCheckInTheCustomerSeesTheCode() {
        Booking booking = booking();
        booking.setCheckedInAt(START);

        BookingDetailsResponse details = bookingService.getBookingById(1L, "t", new RequestingUser(2L, false));

        assertThat(details.getAccessCode()).isEqualTo("482913");
        assertThat(details.getCheckedInAt()).isEqualTo(START);
    }

    @Test
    void adminsAlwaysSeeTheCode() {
        booking();
        assertThat(bookingService.getBookingById(1L, "t", new RequestingUser(9L, true)).getAccessCode()).isEqualTo("482913");
    }

    @Test
    void aConfirmedBookingShowsHowToGetInAlreadyBeforeTheCheckIn() {
        booking();
        when(studioClient.getAccessInstructions(3L)).thenReturn("Hintereingang, 2. Stock");

        assertThat(bookingService.getBookingById(1L, "t", new RequestingUser(2L, false)).getAccessInstructions())
                .isEqualTo("Hintereingang, 2. Stock");
    }

    @Test
    void aCancelledBookingShowsNoAccessInstructions() {
        booking().setStatus(BookingStatus.CANCELLED);
        when(studioClient.getAccessInstructions(3L)).thenReturn("Hintereingang");

        assertThat(bookingService.getBookingById(1L, "t", new RequestingUser(2L, false)).getAccessInstructions()).isNull();
        verify(studioClient, never()).getAccessInstructions(anyLong());
    }
}

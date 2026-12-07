package com.bcube.bookingservice.service;

import com.bcube.bookingservice.client.PaymentClient;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import org.junit.jupiter.api.Test;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;
import java.util.List;

import static org.mockito.ArgumentMatchers.anyLong;
import static org.mockito.Mockito.*;

class UnpaidBookingExpiryServiceTest {

    private final BookingRepository bookingRepository = mock(BookingRepository.class);
    private final BookingService bookingService = mock(BookingService.class);
    private final PaymentClient paymentClient = mock(PaymentClient.class);
    private final Instant now = Instant.parse("2026-12-07T10:00:00Z");

    private final UnpaidBookingExpiryService service = new UnpaidBookingExpiryService(
            bookingRepository, bookingService, paymentClient, BookingRules.DEFAULTS, Clock.fixed(now, ZoneOffset.UTC));

    @Test
    void bookingsUnpaidForLongerThanTheHoldExpireAndTheirPaymentIsStopped() {
        when(bookingRepository.findAllByStatusAndCreatedAtBefore(BookingStatus.PENDING, now.minusSeconds(15 * 60)))
                .thenReturn(List.of(Booking.builder().id(1L).build(), Booking.builder().id(2L).build()));
        when(bookingService.expireUnpaidBooking(1L)).thenReturn(true);
        when(bookingService.expireUnpaidBooking(2L)).thenReturn(false); // paid meanwhile

        service.expireUnpaidBookings();

        verify(paymentClient).cancelPayment(1L);
        verify(paymentClient, never()).cancelPayment(2L);
    }

    @Test
    void oneFailureDoesNotStopTheOthers() {
        when(bookingRepository.findAllByStatusAndCreatedAtBefore(any(), any()))
                .thenReturn(List.of(Booking.builder().id(1L).build(), Booking.builder().id(2L).build()));
        when(bookingService.expireUnpaidBooking(anyLong())).thenReturn(true);
        doThrow(new RuntimeException("payment-service down")).when(paymentClient).cancelPayment(1L);

        service.expireUnpaidBookings();

        verify(paymentClient).cancelPayment(2L);
    }

    private static <T> T any() {
        return org.mockito.ArgumentMatchers.any();
    }
}

package com.bcube.bookingservice.service.impl;

import com.bcube.bookingservice.client.AccessCodeClient;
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
            mock(PaymentClient.class), mock(NotificationClient.class), ipAbuseGuardService
    );

    private static final RequestingUser OWNER = new RequestingUser(2L, false);

    /** Asks for smartlock 4 - which is not this studio's lock. */
    private static BookStudioRequest request() {
        String date = LocalDate.now().plusDays(3).format(DateTimeFormatter.ofPattern("dd.MM.yyyy"));
        return new BookStudioRequest(2L, 3L, 4L, date, "10:00", "12:00", null);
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
}

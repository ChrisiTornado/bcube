package com.bcube.bookingservice.service.impl;

import com.bcube.bookingservice.client.AccessCodeClient;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.client.NotificationClient;
import com.bcube.bookingservice.client.PaymentClient;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.client.UserClient;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.security.RequestingUser;
import com.bcube.bookingservice.service.IpAbuseGuardService;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.LocalDate;
import java.util.Optional;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class BookingServiceImplStornoTest {

    private final BookingRepository bookingRepository = mock(BookingRepository.class);
    private final UserClient userClient = mock(UserClient.class);
    private final StudioClient studioClient = mock(StudioClient.class);
    private final AccessCodeClient accessCodeClient = mock(AccessCodeClient.class);
    private final PaymentClient paymentClient = mock(PaymentClient.class);
    private final NotificationClient notificationClient = mock(NotificationClient.class);
    private final IpAbuseGuardService ipAbuseGuardService = mock(IpAbuseGuardService.class);

    private final BookingServiceImpl bookingService = new BookingServiceImpl(
            bookingRepository, userClient, studioClient, accessCodeClient, paymentClient, notificationClient, ipAbuseGuardService, BookingRules.DEFAULTS, mock(com.bcube.security.AuditLog.class)
    );

    private static final RequestingUser OWNER = new RequestingUser(2L, false);

    {
        // The targeted updates act on the booking findById returns, as the database would.
        when(bookingRepository.changeStatusIfUnchanged(anyLong(), any(), any())).thenAnswer(call -> bookingRepository.findById(call.getArgument(0))
                .filter(b -> b.getStatus() == call.getArgument(1) && b.getCheckedInAt() == null)
                .map(b -> { b.setStatus(call.getArgument(2)); return 1; }).orElse(0));
        when(bookingRepository.clearAccessPending(anyLong())).thenAnswer(call -> bookingRepository.findById(call.getArgument(0))
                .map(b -> { b.setAccessPendingSince(null); b.setAccessAlertSentAt(null); return 1; }).orElse(0));
        when(bookingRepository.markAccessAlertSent(anyLong(), any())).thenAnswer(call -> bookingRepository.findById(call.getArgument(0))
                .map(b -> { b.setAccessAlertSentAt(call.getArgument(1)); return 1; }).orElse(0));
    }

    private Booking confirmedBooking(Instant startTime) {
        Booking booking = Booking.builder()
                .id(1L)
                .userId(2L)
                .studioId(3L)
                .smartlockId(4L)
                .date(LocalDate.now())
                .startTime(startTime)
                .endTime(startTime.plusSeconds(3600))
                .status(BookingStatus.CONFIRMED)
                .createdAt(Instant.now())
                .build();
        when(bookingRepository.findById(1L)).thenReturn(Optional.of(booking));
        when(userClient.getUserById(anyLong(), anyString())).thenReturn(mock(UserDto.class));
        when(studioClient.getStudioById(anyLong())).thenReturn(mock(StudioDto.class));
        return booking;
    }

    @Test
    void refundsFullyWhenCancelledMoreThan48hBeforeStart() {
        confirmedBooking(Instant.now().plusSeconds(72 * 3600));

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(paymentClient).refund(1L, 100);
    }

    @Test
    void refundsHalfWhenCancelledBetween48hAnd24hBeforeStart() {
        confirmedBooking(Instant.now().plusSeconds(36 * 3600));

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(paymentClient).refund(1L, 50);
    }

    @Test
    void refundsNothingWhenCancelledWithin24hOfStart() {
        confirmedBooking(Instant.now().plusSeconds(12 * 3600));

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(paymentClient, never()).refund(anyLong(), anyInt());
    }

    @Test
    void doesNotRefundBookingsThatWereNeverConfirmed() {
        Booking booking = Booking.builder()
                .id(1L)
                .userId(2L)
                .studioId(3L)
                .date(LocalDate.now())
                .startTime(Instant.now().plusSeconds(48 * 3600))
                .endTime(Instant.now().plusSeconds(48 * 3600 + 3600))
                .status(BookingStatus.PENDING)
                .createdAt(Instant.now())
                .build();
        when(bookingRepository.findById(1L)).thenReturn(Optional.of(booking));
        when(userClient.getUserById(anyLong(), anyString())).thenReturn(mock(UserDto.class));
        when(studioClient.getStudioById(anyLong())).thenReturn(mock(StudioDto.class));

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(paymentClient, never()).refund(anyLong(), anyInt());
    }

    @Test
    void stornoSucceedsEvenWhenRefundCallFails() {
        confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        doThrow(new RuntimeException("payment-service down")).when(paymentClient).refund(anyLong(), anyInt());

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(bookingRepository).changeStatusIfUnchanged(1L, BookingStatus.CONFIRMED, BookingStatus.CANCELLED);
    }

    @Test
    void aCheckedInBookingCannotBeCancelled() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(10 * 60));
        booking.setCheckedInAt(Instant.now());

        org.assertj.core.api.Assertions.assertThatThrownBy(() -> bookingService.stornoBooking(1L, "127.0.0.1", "t", OWNER))
                .hasMessage("Nach dem Einchecken kann die Buchung nicht mehr storniert werden");
        verify(paymentClient, never()).refund(anyLong(), anyInt());
    }

    private Booking pendingBooking() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        booking.setStatus(BookingStatus.PENDING);
        return booking;
    }

    @Test
    void leavingThePaymentStepStopsThePaymentWithoutMailOrAbuseCount() {
        pendingBooking();

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(paymentClient).cancelPayment(1L);
        verify(ipAbuseGuardService, never()).recordCancellationAndEvaluate(anyString());
        verifyNoInteractions(notificationClient);
    }

    @Test
    void anAdminCancellingSomeonesBookingRefundsInFullAndIsNotCounted() {
        confirmedBooking(Instant.now().plusSeconds(2 * 3600));

        bookingService.stornoBooking(1L, "127.0.0.1", "token", new RequestingUser(99L, true));

        verify(paymentClient).refund(1L, 100);
        verify(ipAbuseGuardService, never()).recordCancellationAndEvaluate(anyString());
    }

    @Test
    void aCancelledBookingCannotBeCancelledAgain() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        booking.setStatus(BookingStatus.CANCELLED);

        org.assertj.core.api.Assertions.assertThatThrownBy(() -> bookingService.stornoBooking(1L, "127.0.0.1", "t", OWNER))
                .hasMessage("Diese Buchung ist bereits storniert");
        verifyNoInteractions(notificationClient);
    }

    @Test
    void aPaymentForABookingThatNoLongerWaitsIsNotConfirmed() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        booking.setStatus(BookingStatus.FAILED);
        when(bookingRepository.findByIdForUpdate(1L)).thenReturn(java.util.Optional.of(booking));

        org.assertj.core.api.Assertions.assertThat(bookingService.updatePaymentStatus(1L, "SUCCEEDED")).isFalse();
        verifyNoInteractions(accessCodeClient);
    }

    @Test
    void nukiBrieflyUnreachableKeepsThePaidBookingAndTheCodeFollows() {
        Booking booking = pendingBooking();
        when(bookingRepository.findByIdForUpdate(1L)).thenReturn(java.util.Optional.of(booking));
        when(userClient.getUserByIdAsService(anyLong())).thenReturn(mock(UserDto.class));
        when(accessCodeClient.generateAccessCode(any())).thenThrow(new RuntimeException("Nuki down"));

        org.assertj.core.api.Assertions.assertThat(bookingService.updatePaymentStatus(1L, "SUCCEEDED")).isTrue();
        org.assertj.core.api.Assertions.assertThat(booking.getStatus()).isEqualTo(BookingStatus.CONFIRMED);
        org.assertj.core.api.Assertions.assertThat(booking.getAccessPendingSince()).isNotNull();
        verify(notificationClient).sendBookingConfirmed(any(), any(), any(), any(), any());

        // Nuki back: the next try puts the code on the lock.
        reset(accessCodeClient);
        when(accessCodeClient.generateAccessCode(any())).thenReturn(new com.bcube.bookingservice.service.dto.response.AccessCodeResponse());
        org.assertj.core.api.Assertions.assertThat(bookingService.retryAccessCode(booking, Instant.now())).isTrue();
        org.assertj.core.api.Assertions.assertThat(booking.getAccessPendingSince()).isNull();
        verify(notificationClient, never()).sendOpsAlert(any(), any(), any(), any(), any());
    }

    @Test
    void aCodeStillMissingAfterAWhileAlertsTheTeamOnce() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        when(accessCodeClient.generateAccessCode(any())).thenThrow(new RuntimeException("Nuki down"));
        Instant paid = Instant.now();
        booking.setAccessPendingSince(paid);

        bookingService.retryAccessCode(booking, paid.plusSeconds(5 * 60));
        verify(notificationClient, never()).sendOpsAlert(any(), any(), any(), any(), any());

        bookingService.retryAccessCode(booking, paid.plusSeconds(16 * 60));
        bookingService.retryAccessCode(booking, paid.plusSeconds(30 * 60));
        verify(notificationClient, times(1)).sendOpsAlert(eq("ACCESS_CODE_MISSING"), eq(1L), any(), any(), eq("Nuki down"));
        org.assertj.core.api.Assertions.assertThat(booking.getAccessPendingSince()).isEqualTo(paid);
    }

    @Test
    void shortlyBeforeTheStartAMissingCodeAlertsAtOnce() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(3600));
        when(accessCodeClient.generateAccessCode(any())).thenThrow(new RuntimeException("Nuki down"));
        booking.setAccessPendingSince(Instant.now());

        bookingService.retryAccessCode(booking, Instant.now());

        verify(notificationClient).sendOpsAlert(eq("ACCESS_CODE_MISSING"), eq(1L), any(), any(), any());
    }

    @Test
    void aCancelledOrFinishedBookingStopsWaitingForItsCode() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        booking.setStatus(BookingStatus.CANCELLED);
        booking.setAccessPendingSince(Instant.now());

        org.assertj.core.api.Assertions.assertThat(bookingService.retryAccessCode(booking, Instant.now())).isFalse();
        org.assertj.core.api.Assertions.assertThat(booking.getAccessPendingSince()).isNull();
        verifyNoInteractions(accessCodeClient);
    }

    @Test
    void aBookingCancelledWhileItsCodeIsMadeLosesTheCodeAgain() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        booking.setAccessPendingSince(Instant.now());
        // Nuki answers, but meanwhile the customer cancelled (their storno found no code to remove).
        when(accessCodeClient.generateAccessCode(any())).thenAnswer(call -> {
            booking.setStatus(BookingStatus.CANCELLED);
            return mock(com.bcube.bookingservice.service.dto.response.AccessCodeResponse.class);
        });

        org.assertj.core.api.Assertions.assertThat(bookingService.retryAccessCode(booking, Instant.now())).isFalse();
        verify(accessCodeClient).deleteAccessCode(1L);
        verify(bookingRepository, never()).save(any());
    }

    @Test
    void aStornoNeverOverwritesACheckInThatCameFirst() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        // Read before the check-in, written after it: the database refuses the stale storno.
        doReturn(0).when(bookingRepository).changeStatusIfUnchanged(1L, BookingStatus.CONFIRMED, BookingStatus.CANCELLED);

        org.assertj.core.api.Assertions.assertThatThrownBy(() -> bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER))
                .isInstanceOf(org.springframework.web.server.ResponseStatusException.class)
                .hasMessageContaining("gerade geändert");
        verify(paymentClient, never()).refund(anyLong(), anyInt());
        verifyNoInteractions(accessCodeClient);
        org.assertj.core.api.Assertions.assertThat(booking.getStatus()).isEqualTo(BookingStatus.CONFIRMED);
    }

    @Test
    void aFailedRefundAlertsTheTeamButTheStornoStands() {
        confirmedBooking(Instant.now().plusSeconds(72 * 3600));
        doThrow(new RuntimeException("Stripe down")).when(paymentClient).refund(1L, 100);

        bookingService.stornoBooking(1L, "127.0.0.1", "token", OWNER);

        verify(notificationClient).sendOpsAlert(eq("REFUND_FAILED"), eq(1L), any(), any(), contains("Stripe down"));
    }

    @Test
    void aRedeliveredSuccessForAConfirmedBookingStaysConfirmed() {
        Booking booking = confirmedBooking(Instant.now().plusSeconds(48 * 3600));
        when(bookingRepository.findByIdForUpdate(1L)).thenReturn(java.util.Optional.of(booking));

        org.assertj.core.api.Assertions.assertThat(bookingService.updatePaymentStatus(1L, "SUCCEEDED")).isTrue();
        verifyNoInteractions(accessCodeClient);
    }

    @Test
    void theDoorCodeWorksFromTheCheckInOnSoAnEarlyCheckInCanGoIn() {
        Booking booking = pendingBooking();
        when(bookingRepository.findByIdForUpdate(1L)).thenReturn(java.util.Optional.of(booking));
        when(accessCodeClient.generateAccessCode(any())).thenReturn(new com.bcube.bookingservice.service.dto.response.AccessCodeResponse());
        when(userClient.getUserByIdAsService(anyLong())).thenReturn(mock(UserDto.class));

        bookingService.updatePaymentStatus(1L, "SUCCEEDED");

        var request = org.mockito.ArgumentCaptor.forClass(com.bcube.bookingservice.service.dto.request.AccessRequest.class);
        verify(accessCodeClient).generateAccessCode(request.capture());
        org.assertj.core.api.Assertions.assertThat(Instant.parse(request.getValue().getValidFrom()))
                .isCloseTo(BookingRules.DEFAULTS.checkInOpensAt(booking.getStartTime()), org.assertj.core.api.Assertions.within(1, java.time.temporal.ChronoUnit.SECONDS));
    }
}

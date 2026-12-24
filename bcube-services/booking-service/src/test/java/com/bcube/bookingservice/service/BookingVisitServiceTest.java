package com.bcube.bookingservice.service;

import com.bcube.bookingservice.service.dto.response.PendingVisitResponse;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.persistance.entity.*;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.persistance.repository.IncidentRepository;
import com.bcube.bookingservice.service.dto.request.ConditionReportRequest;
import com.bcube.bookingservice.service.dto.request.ConditionReportRequest.Condition;
import com.bcube.security.RequestingUser;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.Instant;
import java.time.LocalDate;
import java.time.ZoneOffset;
import java.util.Base64;
import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.*;

class BookingVisitServiceTest {
    private static final Instant START = Instant.parse("2026-12-10T11:00:00Z");
    private static final Instant END = START.plusSeconds(2 * 3600);
    private static final RequestingUser OWNER = new RequestingUser(2L, false);
    private static final String JPEG = Base64.getEncoder().encodeToString(new byte[]{(byte) 0xFF, (byte) 0xD8, (byte) 0xFF, 0x00, 0x01});
    private static final String PNG = Base64.getEncoder().encodeToString(new byte[]{(byte) 0x89, 'P', 'N', 'G', 0x0D, 0x0A, 0x1A, 0x0A, 0x00});

    private final BookingRepository bookings = mock(BookingRepository.class);
    private final IncidentRepository incidents = mock(IncidentRepository.class);
    private final ApplicationEventPublisher events = mock(ApplicationEventPublisher.class);

    private BookingVisitService at(Instant now) {
        return new BookingVisitService(bookings, incidents, BookingRules.DEFAULTS, events, Clock.fixed(now, ZoneOffset.UTC));
    }

    private Booking booking(BookingStatus status) {
        Booking booking = Booking.builder().id(1L).userId(2L).studioId(3L).date(LocalDate.of(2026, 12, 10))
                .startTime(START).endTime(END).status(status).build();
        when(bookings.findByIdForUpdate(1L)).thenReturn(Optional.of(booking));
        return booking;
    }

    private static ConditionReportRequest ok() {
        return new ConditionReportRequest(Condition.OK, null, null);
    }

    private static ConditionReportRequest issue(String description, List<String> images) {
        return new ConditionReportRequest(Condition.ISSUE, description, images);
    }

    @Test
    void checkInOpensAtTheStartAndClosesAtTheEnd() {
        booking(BookingStatus.CONFIRMED);
        assertThatThrownBy(() -> at(START.minusSeconds(60)).checkIn(1L, ok(), OWNER))
                .isInstanceOf(IllegalArgumentException.class)
                .hasMessage("Einchecken ist ab 12:00 Uhr möglich");

        assertThatThrownBy(() -> at(END).checkIn(1L, ok(), OWNER))
                .hasMessage("Diese Buchung ist bereits vorbei");
    }

    @Test
    void everythingFineChecksInWithoutAnIncident() {
        Booking booking = booking(BookingStatus.CONFIRMED);
        Instant now = START;

        at(now).checkIn(1L, ok(), OWNER);

        assertThat(booking.getCheckedInAt()).isEqualTo(now);
        verify(incidents, never()).save(any());
        verify(events, never()).publishEvent(any());
    }

    @Test
    void aReportedProblemBecomesAnIncidentWithPhotosAndIsAnnounced() {
        Booking booking = booking(BookingStatus.CONFIRMED);

        at(START).checkIn(1L, issue("  Lampe kaputt  ", List.of(JPEG, "data:image/png;base64," + PNG)), OWNER);

        ArgumentCaptor<Incident> saved = ArgumentCaptor.forClass(Incident.class);
        verify(incidents).save(saved.capture());
        Incident incident = saved.getValue();
        assertThat(incident.getDescription()).isEqualTo("Lampe kaputt");
        assertThat(incident.getPhase()).isEqualTo(IncidentPhase.CHECK_IN);
        assertThat(incident.getStatus()).isEqualTo(IncidentStatus.OPEN);
        assertThat(incident.getStudioId()).isEqualTo(3L);
        assertThat(incident.getImages()).extracting(IncidentImage::getContentType).containsExactly("image/jpeg", "image/png");
        assertThat(incident.getImages()).extracting(IncidentImage::getPosition).containsExactly(0, 1);
        verify(events).publishEvent(any(BookingVisitService.IncidentReported.class));
        assertThat(booking.getCheckedInAt()).isNotNull();
    }

    @Test
    void aProblemNeedsADescriptionAndAtMostThreeJpegOrPngPhotos() {
        Booking booking = booking(BookingStatus.CONFIRMED);
        BookingVisitService service = at(START);

        assertThatThrownBy(() -> service.checkIn(1L, issue(" ", List.of()), OWNER)).hasMessage("Bitte beschreibe das Problem");
        assertThatThrownBy(() -> service.checkIn(1L, issue("x", List.of(JPEG, JPEG, JPEG, JPEG)), OWNER))
                .hasMessage("Höchstens 3 Fotos pro Meldung");
        String gif = Base64.getEncoder().encodeToString("GIF89a".getBytes());
        assertThatThrownBy(() -> service.checkIn(1L, issue("x", List.of(gif)), OWNER)).hasMessage("Fotos müssen JPEG oder PNG sein");
        assertThatThrownBy(() -> service.checkIn(1L, issue("x", List.of("%%%")), OWNER)).hasMessage("Ein Foto konnte nicht gelesen werden");
        assertThat(booking.getCheckedInAt()).as("nothing changes on a refused report").isNull();
    }

    @Test
    void onlyTheCustomerChecksInAndOnlyOnce() {
        Booking booking = booking(BookingStatus.CONFIRMED);
        assertThatThrownBy(() -> at(START).checkIn(1L, ok(), new RequestingUser(9L, true)))
                .isInstanceOf(ResponseStatusException.class);

        booking.setCheckedInAt(START);
        assertThatThrownBy(() -> at(START).checkIn(1L, ok(), OWNER)).hasMessageContaining("bereits eingecheckt");
    }

    @Test
    void unpaidOrCancelledBookingsCannotBeCheckedIn() {
        booking(BookingStatus.PENDING);
        assertThatThrownBy(() -> at(START).checkIn(1L, ok(), OWNER)).hasMessage("Diese Buchung kann nicht eingecheckt werden");
    }

    @Test
    void checkOutNeedsTheCheckInEndsTheBookingAndMayComeEarly() {
        Booking booking = booking(BookingStatus.CONFIRMED);
        assertThatThrownBy(() -> at(START).checkOut(1L, ok(), OWNER)).hasMessage("Bitte checke zuerst ein");

        booking.setCheckedInAt(START);
        Instant early = START.plusSeconds(1800);
        at(early).checkOut(1L, issue("Fenster klemmt", null), OWNER);

        assertThat(booking.getCheckedOutAt()).isEqualTo(early);
        assertThat(booking.getStatus()).isEqualTo(BookingStatus.DONE);
        ArgumentCaptor<Incident> saved = ArgumentCaptor.forClass(Incident.class);
        verify(incidents).save(saved.capture());
        assertThat(saved.getValue().getPhase()).isEqualTo(IncidentPhase.CHECK_OUT);

        assertThatThrownBy(() -> at(early).checkOut(1L, ok(), OWNER)).hasMessageContaining("bereits ausgecheckt");
    }

    @Test
    void checkOutStaysPossibleForTheGracePeriodAfterTheEnd() {
        Booking booking = booking(BookingStatus.DONE); // the scheduler closed it at the end
        booking.setCheckedInAt(START);

        assertThatThrownBy(() -> at(END.plusSeconds(61 * 60)).checkOut(1L, ok(), OWNER))
                .hasMessage("Auschecken ist für diese Buchung nicht mehr möglich");

        at(END.plusSeconds(30 * 60)).checkOut(1L, ok(), OWNER);
        assertThat(booking.getCheckedOutAt()).isNotNull();
    }

    @Test
    void aCheckInWithoutSignalIsSentLaterWithItsTime() {
        Booking booking = booking(BookingStatus.CONFIRMED);
        Instant atTheDoor = START.plusSeconds(5 * 60);
        ConditionReportRequest report = ok();
        report.setReportedAt(atTheDoor);

        // Signal again an hour later, after the end even (the scheduler closed the booking).
        booking.setStatus(BookingStatus.DONE);
        at(END.plusSeconds(600)).checkIn(1L, report, OWNER);

        assertThat(booking.getCheckedInAt()).isEqualTo(atTheDoor);
    }

    @Test
    void anOfflineTimeMayNotLieInTheFutureOrTooFarBack() {
        booking(BookingStatus.CONFIRMED);
        ConditionReportRequest future = ok();
        future.setReportedAt(START.plusSeconds(3600));
        assertThatThrownBy(() -> at(START).checkIn(1L, future, OWNER)).isInstanceOf(IllegalArgumentException.class);

        ConditionReportRequest old = ok();
        old.setReportedAt(START);
        assertThatThrownBy(() -> at(START.plus(java.time.Duration.ofHours(30))).checkIn(1L, old, OWNER))
                .isInstanceOf(IllegalArgumentException.class);
    }

    @Test
    void theCheckInIsDueOnceTheCodeWasEnteredAndTheCheckOutOnceTheTimeIsUp() {
        Booking booking = booking(BookingStatus.CONFIRMED);
        when(bookings.findAllByUserIdAndStatusInAndStartTimeLessThanEqualAndEndTimeAfter(any(), any(), any(), any()))
                .thenReturn(List.of(booking));
        assertThat(at(START).pending(2L)).isEmpty();

        booking.setDoorEntryAt(START);
        assertThat(at(START).pending(2L)).map(BookingVisitService.Pending::step)
                .contains(PendingVisitResponse.Step.CHECK_IN);

        booking.setCheckedInAt(START);
        assertThat(at(START.plusSeconds(60)).pending(2L)).isEmpty();
        assertThat(at(END).pending(2L)).map(BookingVisitService.Pending::step)
                .contains(PendingVisitResponse.Step.CHECK_OUT);

        booking.setCheckedOutAt(END);
        assertThat(at(END).pending(2L)).isEmpty();
    }
}

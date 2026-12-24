package com.bcube.bookingservice.service;

import java.util.Optional;
import com.bcube.bookingservice.service.dto.response.PendingVisitResponse;
import com.bcube.bookingservice.config.BookingRules;
import com.bcube.bookingservice.exception.BookingNotFoundException;
import com.bcube.bookingservice.persistance.entity.*;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.persistance.repository.IncidentRepository;
import com.bcube.bookingservice.service.dto.request.ConditionReportRequest;
import com.bcube.security.RequestingUser;
import lombok.RequiredArgsConstructor;
import org.springframework.context.ApplicationEventPublisher;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.Base64;
import java.util.List;

/**
 * Check-in and check-out of a booking by its customer. Both ask "Alles in Ordnung?"; a reported
 * problem becomes an {@link Incident} and the admins get a mail (after the commit).
 * <ul>
 *   <li>Check-in: CONFIRMED, from {@link BookingRules#checkInOpensAt} until the end, once. Only
 *       then does the customer see the door code.</li>
 *   <li>Check-out: after the check-in, until {@link BookingRules#checkOutClosesAt}, once. Ends
 *       the booking (DONE); leaving early changes nothing else (no refund, code stays valid).</li>
 * </ul>
 */
@Service
@RequiredArgsConstructor
public class BookingVisitService {
    /** Per photo, after decoding; clients scale photos to 1600 px, which stays far below. */
    static final int MAX_IMAGE_BYTES = 5 * 1024 * 1024;
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm").withZone(ZoneId.of("Europe/Vienna"));

    private final BookingRepository bookingRepository;
    private final IncidentRepository incidentRepository;
    private final BookingRules bookingRules;
    private final ApplicationEventPublisher events;
    private final Clock bookingClock;

    /** Published after an incident is saved; {@link IncidentNotifier} mails it after the commit. */
    public record IncidentReported(Long incidentId) { }

    /** A booking of this user that waits for its check-in or check-out, with the step. */
    public record Pending(Booking booking, PendingVisitResponse.Step step) { }

    /**
     * Check-in: from the moment the code was entered at the door until the end. Check-out: once the
     * time is up, as long as it is still possible.
     */
    @Transactional(readOnly = true)
    public Optional<Pending> pending(Long userId) {
        Instant now = Instant.now(bookingClock);
        Instant graceStart = now.minus(java.time.Duration.ofMinutes(bookingRules.checkOutGraceMinutes()));
        for (Booking booking : bookingRepository.findAllByUserIdAndStatusInAndStartTimeLessThanEqualAndEndTimeAfter(
                userId, List.of(BookingStatus.CONFIRMED, BookingStatus.DONE), now, graceStart)) {
            boolean ended = !now.isBefore(booking.getEndTime());
            if (booking.getCheckedInAt() != null) {
                if (ended && booking.getCheckedOutAt() == null) {
                    return Optional.of(new Pending(booking, PendingVisitResponse.Step.CHECK_OUT));
                }
            } else if (!ended && booking.getStatus() == BookingStatus.CONFIRMED && booking.getDoorEntryAt() != null) {
                return Optional.of(new Pending(booking, PendingVisitResponse.Step.CHECK_IN));
            }
        }
        return Optional.empty();
    }

    @Transactional
    public void checkIn(Long bookingId, ConditionReportRequest report, RequestingUser requester) {
        Booking booking = lockOwnBooking(bookingId, requester);
        Instant now = reportedTime(report);
        // DONE: an offline check-in sent after the end (the scheduler closed the booking meanwhile).
        boolean lateOffline = report.getReportedAt() != null && booking.getStatus() == BookingStatus.DONE;

        if (booking.getStatus() != BookingStatus.CONFIRMED && !lateOffline) {
            throw new IllegalArgumentException("Diese Buchung kann nicht eingecheckt werden");
        }
        if (booking.getCheckedInAt() != null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Du bist bereits eingecheckt");
        }
        Instant opensAt = bookingRules.checkInOpensAt(booking.getStartTime());
        if (now.isBefore(opensAt)) {
            throw new IllegalArgumentException("Einchecken ist ab " + TIME.format(opensAt) + " Uhr möglich");
        }
        if (!now.isBefore(booking.getEndTime())) {
            throw new IllegalArgumentException("Diese Buchung ist bereits vorbei");
        }

        report(booking, report, IncidentPhase.CHECK_IN, now);
        booking.setCheckedInAt(now);
        bookingRepository.save(booking);
    }

    @Transactional
    public void checkOut(Long bookingId, ConditionReportRequest report, RequestingUser requester) {
        Booking booking = lockOwnBooking(bookingId, requester);
        Instant now = reportedTime(report);

        if (booking.getCheckedInAt() == null) {
            throw new IllegalArgumentException("Bitte checke zuerst ein");
        }
        if (booking.getCheckedOutAt() != null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Du bist bereits ausgecheckt");
        }
        // DONE: the end passed and the scheduler closed it, but the grace period still runs.
        if (booking.getStatus() != BookingStatus.CONFIRMED && booking.getStatus() != BookingStatus.DONE) {
            throw new IllegalArgumentException("Diese Buchung kann nicht ausgecheckt werden");
        }
        if (now.isAfter(bookingRules.checkOutClosesAt(booking.getEndTime()))) {
            throw new IllegalArgumentException("Auschecken ist für diese Buchung nicht mehr möglich");
        }

        report(booking, report, IncidentPhase.CHECK_OUT, now);
        booking.setCheckedOutAt(now);
        booking.setStatus(BookingStatus.DONE);
        bookingRepository.save(booking);
    }

    /**
     * When it happened: now, or the time the app recorded without signal. Not in the future (two
     * minutes of clock drift allowed) and at most {@link BookingRules#offlineReportHours} back.
     */
    private Instant reportedTime(ConditionReportRequest report) {
        Instant now = Instant.now(bookingClock);
        Instant reported = report.getReportedAt();
        if (reported == null) {
            return now;
        }
        if (reported.isAfter(now.plus(java.time.Duration.ofMinutes(2)))
                || reported.isBefore(now.minus(java.time.Duration.ofHours(bookingRules.offlineReportHours())))) {
            throw new IllegalArgumentException("Der Zeitpunkt der Meldung ist ungültig");
        }
        return reported.isAfter(now) ? now : reported;
    }

    private Booking lockOwnBooking(Long bookingId, RequestingUser requester) {
        Booking booking = bookingRepository.findByIdForUpdate(bookingId)
                .orElseThrow(() -> new BookingNotFoundException("Buchung mit ID " + bookingId + " nicht gefunden"));
        // Only the customer: the report is their statement about the cube.
        if (!requester.userId().equals(booking.getUserId())) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Nur wer gebucht hat, kann ein- und auschecken");
        }
        return booking;
    }

    private void report(Booking booking, ConditionReportRequest report, IncidentPhase phase, Instant now) {
        if (report.getCondition() != ConditionReportRequest.Condition.ISSUE) {
            return;
        }
        String description = report.getDescription() == null ? "" : report.getDescription().trim();
        if (description.isEmpty()) {
            throw new IllegalArgumentException("Bitte beschreibe das Problem");
        }
        List<String> images = report.getImages() == null ? List.of() : report.getImages();
        if (images.size() > bookingRules.incidentMaxImages()) {
            throw new IllegalArgumentException("Höchstens " + bookingRules.incidentMaxImages() + " Fotos pro Meldung");
        }

        Incident incident = Incident.builder()
                .bookingId(booking.getId())
                .studioId(booking.getStudioId())
                .userId(booking.getUserId())
                .phase(phase)
                .description(description)
                .status(IncidentStatus.OPEN)
                .createdAt(now)
                .build();
        for (String image : images) {
            incident.addImage(decodeImage(image));
        }
        incidentRepository.save(incident);
        events.publishEvent(new IncidentReported(incident.getId()));
    }

    /** Base64, with or without a {@code data:image/...;base64,} prefix; JPEG or PNG only. */
    static IncidentImage decodeImage(String encoded) {
        String base64 = encoded == null ? "" : encoded.trim();
        int comma = base64.indexOf(',');
        if (base64.startsWith("data:") && comma > 0) {
            base64 = base64.substring(comma + 1);
        }
        byte[] data;
        try {
            data = Base64.getMimeDecoder().decode(base64);
        } catch (IllegalArgumentException e) {
            throw new IllegalArgumentException("Ein Foto konnte nicht gelesen werden");
        }
        if (data.length == 0) {
            throw new IllegalArgumentException("Ein Foto konnte nicht gelesen werden");
        }
        if (data.length > MAX_IMAGE_BYTES) {
            throw new IllegalArgumentException("Ein Foto ist zu groß (höchstens 5 MB)");
        }
        String contentType = contentTypeOf(data);
        if (contentType == null) {
            throw new IllegalArgumentException("Fotos müssen JPEG oder PNG sein");
        }
        return new IncidentImage(contentType, data);
    }

    private static String contentTypeOf(byte[] data) {
        if (data.length > 3 && (data[0] & 0xFF) == 0xFF && (data[1] & 0xFF) == 0xD8 && (data[2] & 0xFF) == 0xFF) {
            return "image/jpeg";
        }
        if (data.length > 8 && (data[0] & 0xFF) == 0x89 && data[1] == 'P' && data[2] == 'N' && data[3] == 'G') {
            return "image/png";
        }
        return null;
    }
}

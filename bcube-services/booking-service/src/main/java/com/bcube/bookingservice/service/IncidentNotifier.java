package com.bcube.bookingservice.service;

import com.bcube.bookingservice.client.NotificationClient;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.client.UserClient;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.Incident;
import com.bcube.bookingservice.persistance.entity.IncidentPhase;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.persistance.repository.IncidentRepository;
import com.bcube.bookingservice.service.dto.Classes.StudioDto;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;
import org.springframework.transaction.annotation.Propagation;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.transaction.event.TransactionPhase;
import org.springframework.transaction.event.TransactionalEventListener;

import java.time.ZoneId;
import java.time.format.DateTimeFormatter;
import java.util.LinkedHashMap;
import java.util.Locale;
import java.util.Map;

/**
 * Mails the admins about a new incident, after the check-in/out has been committed (a mail
 * failure never undoes it). user-service decides who gets it (bcube.incidents.notify-emails).
 */
@Slf4j
@Component
@RequiredArgsConstructor
public class IncidentNotifier {
    private static final ZoneId VIENNA = ZoneId.of("Europe/Vienna");
    private static final DateTimeFormatter DATE = DateTimeFormatter.ofPattern("dd. MMMM yyyy", Locale.GERMAN).withZone(VIENNA);
    private static final DateTimeFormatter TIME = DateTimeFormatter.ofPattern("HH:mm").withZone(VIENNA);

    private final IncidentRepository incidentRepository;
    private final BookingRepository bookingRepository;
    private final UserClient userClient;
    private final StudioClient studioClient;
    private final NotificationClient notificationClient;

    @TransactionalEventListener(phase = TransactionPhase.AFTER_COMMIT)
    @Transactional(propagation = Propagation.REQUIRES_NEW, readOnly = true)
    public void onIncidentReported(BookingVisitService.IncidentReported event) {
        try {
            Incident incident = incidentRepository.findById(event.incidentId()).orElseThrow();
            Booking booking = bookingRepository.findById(incident.getBookingId()).orElseThrow();
            UserDto user = userClient.getUserByIdAsService(incident.getUserId());
            String studioName = studioName(incident.getStudioId());

            Map<String, Object> body = new LinkedHashMap<>();
            body.put("incidentId", incident.getId());
            body.put("studioName", studioName);
            body.put("customerName", user.getFirstName() + " " + user.getLastName());
            body.put("customerEmail", user.getEmail());
            body.put("date", DATE.format(booking.getStartTime()));
            body.put("time", TIME.format(booking.getStartTime()) + " bis " + TIME.format(booking.getEndTime()) + " Uhr");
            body.put("phase", incident.getPhase() == IncidentPhase.CHECK_IN ? "beim Einchecken" : "beim Auschecken");
            body.put("description", incident.getDescription());
            body.put("imageCount", incident.getImages().size());
            notificationClient.sendIncidentReported(body);
        } catch (Exception e) {
            log.error("Meldung {} konnte nicht per Mail gemeldet werden: {}", event.incidentId(), e.getMessage(), e);
        }
    }

    private String studioName(Long studioId) {
        try {
            StudioDto studio = studioClient.getStudioById(studioId);
            return studio.getName();
        } catch (Exception e) {
            return "Cube #" + studioId;
        }
    }
}

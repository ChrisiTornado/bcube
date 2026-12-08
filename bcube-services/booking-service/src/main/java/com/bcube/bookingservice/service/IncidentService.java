package com.bcube.bookingservice.service;

import com.bcube.security.AuditLog;
import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.client.UserClient;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.BookingStatus;
import com.bcube.bookingservice.persistance.entity.Incident;
import com.bcube.bookingservice.persistance.entity.IncidentStatus;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.persistance.repository.IncidentRepository;
import com.bcube.bookingservice.service.dto.Classes.UserDto;
import com.bcube.bookingservice.service.dto.request.UpdateIncidentRequest;
import com.bcube.bookingservice.service.dto.response.IncidentResponse;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

import java.time.Clock;
import java.time.Instant;
import java.util.Base64;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.Set;

/** Admin view of incident reports ("Meldungen"). The controller restricts it to ROLE_ADMIN. */
@Slf4j
@Service
@RequiredArgsConstructor
public class IncidentService {
    private static final Set<BookingStatus> TOOK_PLACE = Set.of(BookingStatus.CONFIRMED, BookingStatus.DONE);

    private final IncidentRepository incidentRepository;
    private final BookingRepository bookingRepository;
    private final UserClient userClient;
    private final StudioClient studioClient;
    private final Clock bookingClock;
    private final AuditLog auditLog;

    @Transactional(readOnly = true)
    public Page<IncidentResponse> list(IncidentStatus status, Long studioId, int page, int size) {
        Page<Incident> incidents = incidentRepository.search(status, studioId, PageRequest.of(page, size));
        Lookups lookups = new Lookups();
        return incidents.map(incident -> toResponse(incident, lookups, false));
    }

    @Transactional(readOnly = true)
    public IncidentResponse get(Long id) {
        return toResponse(find(id), new Lookups(), true);
    }

    @Transactional
    public IncidentResponse update(Long id, UpdateIncidentRequest request) {
        Incident incident = find(id);
        incident.setStatus(request.getStatus());
        String note = request.getAdminNote() == null ? null : request.getAdminNote().trim();
        incident.setAdminNote(note == null || note.isEmpty() ? null : note);
        incident.setResolvedAt(request.getStatus() == IncidentStatus.RESOLVED ? Instant.now(bookingClock) : null);
        incidentRepository.save(incident);
        auditLog.record("INCIDENT_UPDATED", "INCIDENT", incident.getId(),
                "Meldung #" + incident.getId() + " auf " + switch (incident.getStatus()) {
                    case OPEN -> "offen";
                    case IN_PROGRESS -> "in Bearbeitung";
                    case RESOLVED -> "erledigt";
                } + " gesetzt");
        return toResponse(incident, new Lookups(), true);
    }

    /** Open and in-progress incidents (the badge on "Meldungen"). */
    @Transactional(readOnly = true)
    public long unresolvedCount() {
        return incidentRepository.countByStatusNot(IncidentStatus.RESOLVED);
    }

    private Incident find(Long id) {
        return incidentRepository.findById(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Meldung mit ID " + id + " nicht gefunden"));
    }

    private IncidentResponse toResponse(Incident incident, Lookups lookups, boolean details) {
        Optional<Booking> booking = bookingRepository.findById(incident.getBookingId());
        UserDto customer = lookups.user(incident.getUserId());

        List<String> images = null;
        IncidentResponse.PreviousBooking previous = null;
        if (details) {
            images = incident.getImages().stream()
                    .map(image -> "data:" + image.getContentType() + ";base64," + Base64.getEncoder().encodeToString(image.getData()))
                    .toList();
            previous = booking.flatMap(b -> bookingRepository
                            .findFirstByStudioIdAndEndTimeLessThanEqualAndStatusInOrderByEndTimeDesc(b.getStudioId(), b.getStartTime(), TOOK_PLACE))
                    .map(b -> {
                        UserDto user = lookups.user(b.getUserId());
                        return new IncidentResponse.PreviousBooking(b.getId(), b.getUserId(), nameOf(user, b.getUserId()),
                                user == null ? null : user.getEmail(), b.getStartTime(), b.getEndTime(), b.getCheckedOutAt());
                    })
                    .orElse(null);
        }

        return new IncidentResponse(
                incident.getId(),
                incident.getBookingId(),
                incident.getStudioId(),
                lookups.studioName(incident.getStudioId()),
                incident.getUserId(),
                nameOf(customer, incident.getUserId()),
                customer == null ? null : customer.getEmail(),
                customer == null ? null : customer.getPhone(),
                incident.getPhase(),
                incident.getDescription(),
                incident.getStatus(),
                incident.getAdminNote(),
                incident.getCreatedAt(),
                incident.getResolvedAt(),
                booking.map(Booking::getStartTime).orElse(null),
                booking.map(Booking::getEndTime).orElse(null),
                incident.getImages().size(),
                images,
                previous
        );
    }

    private static String nameOf(UserDto user, Long userId) {
        return user == null ? "Gelöschter Account #" + userId : user.getFirstName() + " " + user.getLastName();
    }

    /** One user/studio lookup per id and request (a page shows the same people often). */
    private class Lookups {
        private final Map<Long, Optional<UserDto>> users = new HashMap<>();
        private final Map<Long, String> studios = new HashMap<>();

        UserDto user(Long id) {
            return users.computeIfAbsent(id, key -> {
                try {
                    return Optional.ofNullable(userClient.getUserByIdAsService(key));
                } catch (Exception e) {
                    return Optional.empty();
                }
            }).orElse(null);
        }

        String studioName(Long id) {
            return studios.computeIfAbsent(id, key -> {
                try {
                    return studioClient.getStudioById(key).getName();
                } catch (Exception e) {
                    return "Gelöschter Cube #" + key;
                }
            });
        }
    }
}

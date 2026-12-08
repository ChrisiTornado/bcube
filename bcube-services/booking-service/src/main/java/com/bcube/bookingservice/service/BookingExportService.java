package com.bcube.bookingservice.service;

import com.bcube.bookingservice.client.StudioClient;
import com.bcube.bookingservice.persistance.entity.Booking;
import com.bcube.bookingservice.persistance.entity.Incident;
import com.bcube.bookingservice.persistance.repository.BookingRepository;
import com.bcube.bookingservice.persistance.repository.IncidentRepository;
import lombok.RequiredArgsConstructor;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;

import java.util.HashMap;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;

/** A user's bookings with their check-in/out and incidents, for the data export (user-service). */
@Service
@RequiredArgsConstructor
public class BookingExportService {

    private final BookingRepository bookingRepository;
    private final IncidentRepository incidentRepository;
    private final StudioClient studioClient;

    @Transactional(readOnly = true)
    public List<Map<String, Object>> exportFor(Long userId) {
        Map<Long, List<Incident>> incidents = new HashMap<>();
        for (Incident incident : incidentRepository.findAllByUserIdOrderByCreatedAtAsc(userId)) {
            incidents.computeIfAbsent(incident.getBookingId(), id -> new java.util.ArrayList<>()).add(incident);
        }
        Map<Long, String> studioNames = new HashMap<>();
        return bookingRepository.findAllByUserIdOrderByStartTimeAsc(userId).stream().map(booking -> {
            Map<String, Object> row = new LinkedHashMap<>();
            row.put("id", booking.getId());
            row.put("cube", studioNames.computeIfAbsent(booking.getStudioId(), this::studioName));
            row.put("start", booking.getStartTime());
            row.put("end", booking.getEndTime());
            row.put("status", booking.getStatus());
            row.put("bookedAt", booking.getCreatedAt());
            row.put("checkedInAt", booking.getCheckedInAt());
            row.put("checkedOutAt", booking.getCheckedOutAt());
            row.put("incidents", incidents.getOrDefault(booking.getId(), List.of()).stream().map(this::incident).toList());
            return row;
        }).toList();
    }

    private Map<String, Object> incident(Incident incident) {
        Map<String, Object> row = new LinkedHashMap<>();
        row.put("id", incident.getId());
        row.put("phase", incident.getPhase());
        row.put("description", incident.getDescription());
        row.put("status", incident.getStatus());
        row.put("reportedAt", incident.getCreatedAt());
        row.put("resolvedAt", incident.getResolvedAt());
        return row;
    }

    private String studioName(Long studioId) {
        try {
            return studioClient.getStudioById(studioId).getName();
        } catch (RuntimeException e) {
            return "Cube gelöscht";
        }
    }
}

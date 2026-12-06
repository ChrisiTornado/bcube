package com.bcube.bookingservice.service.dto.response;

import com.bcube.bookingservice.persistance.entity.IncidentPhase;
import com.bcube.bookingservice.persistance.entity.IncidentStatus;

import java.time.Instant;
import java.util.List;

/**
 * An incident for the admins. {@code images} (data URLs) and {@code previousBooking} are only
 * filled in the details, not in the list.
 */
public record IncidentResponse(
        Long id,
        Long bookingId,
        Long studioId,
        String studioName,
        Long userId,
        String customerName,
        String customerEmail,
        String customerPhone,
        IncidentPhase phase,
        String description,
        IncidentStatus status,
        String adminNote,
        Instant createdAt,
        Instant resolvedAt,
        Instant bookingStart,
        Instant bookingEnd,
        int imageCount,
        List<String> images,
        PreviousBooking previousBooking
) {
    /** The booking of the same cube just before (who most likely left the problem). */
    public record PreviousBooking(Long bookingId, Long userId, String customerName, String customerEmail,
                                  Instant start, Instant end, Instant checkedOutAt) { }
}

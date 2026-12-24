package com.bcube.bookingservice.service.dto.response;

import java.time.Instant;

/** A check-in or check-out the customer has to do now; web and app ask for it until it is done. */
public record PendingVisitResponse(Long bookingId, Step step, String studioName, Instant startTime, Instant endTime) {
    public enum Step { CHECK_IN, CHECK_OUT }
}

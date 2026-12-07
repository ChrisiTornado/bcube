package com.bcube.bookingservice.service.dto.response;

import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
@lombok.NoArgsConstructor
public class AccessCodeResponse {
    private String accessCode;
    /** When the lock accepts the code (null from an older access-service). */
    private java.time.Instant validFrom;
    private java.time.Instant validUntil;

    public AccessCodeResponse(String accessCode) {
        this.accessCode = accessCode;
    }
}

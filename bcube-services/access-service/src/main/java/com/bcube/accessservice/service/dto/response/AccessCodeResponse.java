package com.bcube.accessservice.service.dto.response;

import lombok.AllArgsConstructor;
import lombok.Data;

import java.time.Instant;

/** The PIN and when the lock accepts it. */
@Data
@AllArgsConstructor
public class AccessCodeResponse {
    public int accessCode;
    private Instant validFrom;
    private Instant validUntil;
}

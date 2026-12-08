package com.bcube.userservice.service.dto.request;

import com.bcube.userservice.alerts.OpsAlertKind;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/**
 * Another service hit a problem that needs a person (no door code, a refund that failed, ...).
 * Only {@code kind} is required; the rest fills in the mail where known.
 */
@Data
public class OpsAlertRequest {
    @NotNull
    private OpsAlertKind kind;

    private Long bookingId;

    private String studioName;

    /** When it matters, e.g. the booking's start ("05.03.2027, 18:00"), as the caller formats it. */
    private String when;

    /** Technical detail for whoever fixes it (an error message); shown as is, not translated. */
    private String detail;
}

package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import lombok.Data;

/** booking-service: a customer reported a problem with a cube at check-in or check-out. */
@Data
public class IncidentNotificationRequest {
    @NotNull
    private Long incidentId;

    @NotBlank
    private String studioName;

    @NotBlank
    private String customerName;

    private String customerEmail;

    @NotBlank
    private String date;

    @NotBlank
    private String time;

    /** "beim Einchecken" / "beim Auschecken". */
    @NotBlank
    private String phase;

    @NotBlank
    private String description;

    private int imageCount;
}

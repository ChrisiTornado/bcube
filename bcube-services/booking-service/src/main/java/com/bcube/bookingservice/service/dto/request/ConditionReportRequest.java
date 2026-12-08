package com.bcube.bookingservice.service.dto.request;

import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

import java.util.List;

/**
 * Check-in / check-out: "Alles in Ordnung" ({@code OK}) or "Problem melden" ({@code ISSUE}) with a
 * description and photos (base64, optionally as data URL; at most incidentMaxImages).
 */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class ConditionReportRequest {
    public enum Condition { OK, ISSUE }

    @NotNull(message = "Bitte wähle aus, ob alles in Ordnung ist")
    private Condition condition;

    @Size(max = 2000, message = "Die Beschreibung darf höchstens 2000 Zeichen haben")
    private String description;

    private List<String> images;

    /**
     * When the customer actually checked in/out, if the app had no signal then and sends the
     * report later. Empty: now. Must lie in the past (and at most offlineReportHours back).
     */
    private java.time.Instant reportedAt;

    public ConditionReportRequest(Condition condition, String description, List<String> images) {
        this(condition, description, images, null);
    }
}

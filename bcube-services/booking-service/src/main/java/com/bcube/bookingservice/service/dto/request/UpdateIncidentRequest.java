package com.bcube.bookingservice.service.dto.request;

import com.bcube.bookingservice.persistance.entity.IncidentStatus;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.NoArgsConstructor;

/** Admin: the incident's state and an internal note. */
@Data
@NoArgsConstructor
@AllArgsConstructor
public class UpdateIncidentRequest {
    @NotNull(message = "Status ist erforderlich")
    private IncidentStatus status;

    @Size(max = 2000, message = "Die Notiz darf höchstens 2000 Zeichen haben")
    private String adminNote;
}

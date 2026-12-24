package com.bcube.studioservice.service.dto;

import com.bcube.security.util.ValidationPatterns;
import com.bcube.studioservice.persistance.entity.EquipmentCategory;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** One piece of equipment, in requests and responses. */
public record EquipmentItem(
        @NotNull(message = "Kategorie ist erforderlich") EquipmentCategory category,
        @NotBlank(message = "Bezeichnung ist erforderlich")
        @Size(max = 100, message = "Bezeichnung darf höchstens 100 Zeichen lang sein")
        @Pattern(regexp = ValidationPatterns.LINE, message = ValidationPatterns.LINE_MESSAGE) String name
) {
}

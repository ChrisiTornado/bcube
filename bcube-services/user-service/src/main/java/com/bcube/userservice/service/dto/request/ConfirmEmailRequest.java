package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public record ConfirmEmailRequest(
        @NotBlank(message = "Code ist erforderlich")
        @Pattern(regexp = "\\d{6}", message = "Der Code hat 6 Ziffern")
        String code) {
}

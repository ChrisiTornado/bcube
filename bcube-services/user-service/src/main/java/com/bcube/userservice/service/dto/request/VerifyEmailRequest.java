package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/** The code from the sign-up mail, entered before there is a session. */
public record VerifyEmailRequest(
        @NotBlank(message = "E-Mail ist erforderlich") @Email(message = "Ungültige E-Mail-Adresse") String email,
        @NotBlank(message = "Code ist erforderlich") @Pattern(regexp = "\\d{6}", message = "Der Code hat 6 Ziffern") String code) {
}

package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;

public record EmailRequest(@NotBlank(message = "E-Mail ist erforderlich") @Email(message = "Ungültige E-Mail-Adresse") String email) {
}

package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

public record ConfirmEmailRequest(
        @NotBlank(message = "Code ist erforderlich")
        @Pattern(regexp = ValidationPatterns.SIX_DIGITS, message = ValidationPatterns.SIX_DIGITS_MESSAGE)
        String code) {
}

package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;

/** The code from the sign-up mail, entered before there is a session. */
public record VerifyEmailRequest(
        @NotBlank(message = "E-Mail ist erforderlich") @Pattern(regexp = ValidationPatterns.EMAIL, message = ValidationPatterns.EMAIL_MESSAGE) String email,
        @NotBlank(message = "Code ist erforderlich") @Pattern(regexp = ValidationPatterns.SIX_DIGITS, message = ValidationPatterns.SIX_DIGITS_MESSAGE) String code) {
}

package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;

/** The account's language: "de" or "en". */
public record LanguageRequest(
        @NotNull(message = "Sprache fehlt")
        @Pattern(regexp = ValidationPatterns.LANGUAGE, message = "Sprache muss de oder en sein")
        String language) {
}

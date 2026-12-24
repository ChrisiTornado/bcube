package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class AdminUpdateUserRequest {
    private long id;
    @NotBlank(message = "E-Mail-Adresse ist erforderlich")
    @Pattern(regexp = ValidationPatterns.EMAIL, message = ValidationPatterns.EMAIL_MESSAGE)
    private String email;
    @NotBlank(message = "Vorname ist erforderlich")
    @Pattern(regexp = ValidationPatterns.NAME, message = ValidationPatterns.NAME_MESSAGE)
    private String firstName;
    @NotBlank(message = "Nachname ist erforderlich")
    @Pattern(regexp = ValidationPatterns.NAME, message = ValidationPatterns.NAME_MESSAGE)
    private String lastName;
    @NotBlank(message = "Telefonnummer ist erforderlich")
    @Pattern(regexp = ValidationPatterns.PHONE, message = ValidationPatterns.PHONE_MESSAGE)
    private String phone;
    private boolean isAdmin;
}
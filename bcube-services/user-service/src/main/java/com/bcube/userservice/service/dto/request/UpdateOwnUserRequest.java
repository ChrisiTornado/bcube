package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class UpdateOwnUserRequest {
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
    @NotBlank(message = "Straße und Hausnummer sind erforderlich")
    @Size(max = 100, message = "Straße und Hausnummer: höchstens 100 Zeichen")
    @Pattern(regexp = ValidationPatterns.LINE, message = ValidationPatterns.LINE_MESSAGE)
    private String street;
    @NotBlank(message = "PLZ ist erforderlich")
    @Size(max = 10, message = "PLZ: höchstens 10 Zeichen")
    @Pattern(regexp = ValidationPatterns.PLZ, message = ValidationPatterns.PLZ_MESSAGE)
    private String plz;
    @NotBlank(message = "Ort ist erforderlich")
    @Size(max = 60, message = "Ort: höchstens 60 Zeichen")
    @Pattern(regexp = ValidationPatterns.NAME, message = ValidationPatterns.NAME_MESSAGE)
    private String city;
    @NotBlank(message = "Land ist erforderlich")
    @Size(max = 60, message = "Land: höchstens 60 Zeichen")
    @Pattern(regexp = ValidationPatterns.NAME, message = ValidationPatterns.NAME_MESSAGE)
    private String country;
}

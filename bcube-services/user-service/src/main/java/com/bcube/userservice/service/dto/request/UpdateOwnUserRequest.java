package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.AllArgsConstructor;
import lombok.Data;

@Data
@AllArgsConstructor
public class UpdateOwnUserRequest {
    private long id;
    @NotBlank(message = "E-Mail-Adresse ist erforderlich")
    @Email(message = "Bitte gib eine gültige E-Mail-Adresse ein")
    private String email;
    @NotBlank(message = "Vorname ist erforderlich")
    private String firstName;
    @NotBlank(message = "Nachname ist erforderlich")
    private String lastName;
    @NotBlank(message = "Telefonnummer ist erforderlich")
    private String phone;
    @NotBlank(message = "Straße und Hausnummer sind erforderlich")
    @Size(max = 100, message = "Straße und Hausnummer: höchstens 100 Zeichen")
    private String street;
    @NotBlank(message = "PLZ ist erforderlich")
    @Size(max = 10, message = "PLZ: höchstens 10 Zeichen")
    private String plz;
    @NotBlank(message = "Ort ist erforderlich")
    @Size(max = 60, message = "Ort: höchstens 60 Zeichen")
    private String city;
    @NotBlank(message = "Land ist erforderlich")
    @Size(max = 60, message = "Land: höchstens 60 Zeichen")
    private String country;
}

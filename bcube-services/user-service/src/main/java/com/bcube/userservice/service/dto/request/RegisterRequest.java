package com.bcube.userservice.service.dto.request;

import com.bcube.security.util.ValidationPatterns;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.AssertTrue;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;
import lombok.Data;

@Data
public class RegisterRequest {
    @NotBlank(message = "E-Mail-Adresse ist erforderlich")
    @Pattern(regexp = ValidationPatterns.EMAIL, message = ValidationPatterns.EMAIL_MESSAGE)
    private String email;
    @NotBlank(message = "Passwort ist erforderlich")
    @Size(min = 8, message = "Das Passwort muss mindestens 8 Zeichen lang sein")
    private String password;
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
    /** AGB and privacy policy; the version accepted is the current one (LegalTerms). */
    @AssertTrue(message = "Bitte stimme den AGB und der Datenschutzerklärung zu")
    private boolean acceptTerms;
    @AssertTrue(message = "Bitte bestätige, dass du mindestens 18 Jahre alt bist")
    private boolean confirmAdult;
}

package com.bcube.userservice.service.dto.response;

import com.bcube.userservice.persistance.entity.AuthProvider;
import com.bcube.userservice.persistance.entity.Role;
import jakarta.validation.constraints.NotBlank;
import lombok.AllArgsConstructor;
import lombok.Data;
import lombok.Getter;

@Data
@AllArgsConstructor
public class JwtResponse {
    @NotBlank
    private String token;
    private String type = "Bearer";
    private Long id;
    private String email;
    private Role role;
    private String firstName;
    private String lastName;
    private String phone;
    private AuthProvider authProvider;
    /** Renews the short-lived token (POST /api/auth/refresh); used once, then replaced. */
    private String refreshToken;
    /** False: the apps ask for the current terms (and the age) before anything else. */
    private boolean termsAccepted;
    /** False: the apps ask for the missing name, phone or address first. */
    private boolean profileComplete;
    /** false = an e-mail sign-up that still has to enter the code from the confirmation mail. */
    private boolean emailVerified;
    /** "de" or "en": the account's language; web and app switch to it after signing in. */
    private String language;
}
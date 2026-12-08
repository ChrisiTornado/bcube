package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/**
 * What the web (Sign in with Apple JS) or the iOS app hands over after Apple's sign-in.
 *
 * @param identityToken the id_token Apple issued
 * @param nonce         the random value the client made up; Apple got its SHA-256 (hex), the token carries that
 * @param firstName     only on the very first sign-in does Apple tell the name
 * @param lastName      ditto
 * @param authorizationCode Apple's one-time code: exchanged for a token that is revoked when the
 *                          account is deleted (App Store rule); optional for older clients
 * @param web           from the web popup (the code exchange then names its redirect URI)
 */
public record AppleSignInRequest(
        @NotBlank String identityToken,
        @NotBlank @Size(max = 200) String nonce,
        @Size(max = 100) String firstName,
        @Size(max = 100) String lastName,
        @Size(max = 2000) String authorizationCode,
        Boolean web) {

    public AppleSignInRequest(String identityToken, String nonce, String firstName, String lastName) {
        this(identityToken, nonce, firstName, lastName, null, null);
    }
}

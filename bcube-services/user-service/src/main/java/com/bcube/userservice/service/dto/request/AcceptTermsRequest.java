package com.bcube.userservice.service.dto.request;

import jakarta.validation.constraints.AssertTrue;

/** Accepting the current terms after signing in (Google sign-up, or the terms changed). */
public record AcceptTermsRequest(
        @AssertTrue(message = "Bitte stimme den AGB und der Datenschutzerklärung zu") boolean acceptTerms,
        @AssertTrue(message = "Bitte bestätige, dass du mindestens 18 Jahre alt bist") boolean confirmAdult
) {
}

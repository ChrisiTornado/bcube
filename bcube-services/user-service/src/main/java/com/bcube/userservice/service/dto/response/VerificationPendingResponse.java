package com.bcube.userservice.service.dto.response;

/**
 * After registering: no session yet, the code is on its way to [email]; it is valid for
 * [codeValidMinutes] minutes.
 */
public record VerificationPendingResponse(String email, long codeValidMinutes) {
}

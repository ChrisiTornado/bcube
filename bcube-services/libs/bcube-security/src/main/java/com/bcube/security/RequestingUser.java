package com.bcube.security;

import org.springframework.http.HttpStatus;
import org.springframework.security.oauth2.jwt.Jwt;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

/**
 * The caller of a request, read from the token. The JWT's subject is the user's email (see
 * user-service's JwtTokenProvider), but resources in the other services (Booking.userId,
 * Payment.userId, ...) are keyed by the numeric id, so the token also carries a {@code userId}
 * claim - services can check "does this resource belong to the caller" without a round-trip to
 * user-service.
 */
public record RequestingUser(Long userId, boolean admin) {

    public static RequestingUser from(Jwt jwt) {
        String rawUserId = jwt.getClaimAsString("userId");
        if (rawUserId == null) {
            // Token predates this claim (e.g. a still-valid session from just before a rolling
            // deploy) - reject cleanly instead of a raw NumberFormatException; the client re-logs in.
            throw new ResponseStatusException(HttpStatus.UNAUTHORIZED, "Sitzung ist veraltet, bitte erneut anmelden");
        }

        List<String> roles = jwt.getClaimAsStringList(RolesClaimAuthenticationConverter.ROLES_CLAIM);
        boolean admin = roles != null && roles.contains("ADMIN");
        return new RequestingUser(Long.valueOf(rawUserId), admin);
    }

    public void requireSelfOrAdmin(Long resourceUserId) {
        if (!admin && !userId.equals(resourceUserId)) {
            throw new ResponseStatusException(HttpStatus.FORBIDDEN, "Kein Zugriff auf diese Ressource");
        }
    }
}

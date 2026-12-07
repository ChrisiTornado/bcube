package com.bcube.userservice.security;

import jakarta.servlet.http.Cookie;
import jakarta.servlet.http.HttpServletRequest;
import jakarta.servlet.http.HttpServletResponse;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.http.HttpHeaders;
import org.springframework.http.ResponseCookie;
import org.springframework.stereotype.Component;

import java.time.Duration;

/**
 * The web keeps its refresh token in an HttpOnly cookie that page scripts cannot read (so an
 * injected script cannot steal a 30-day session). The app keeps it in the Keychain/Keystore and
 * sends it in the body. The web asks for the cookie with {@value #TRANSPORT_HEADER}: cookie; the
 * same header is required to use the cookie, which a cross-site form cannot send.
 */
@Component
public class RefreshTokenCookie {
    public static final String NAME = "bcube_refresh";
    public static final String TRANSPORT_HEADER = "X-Refresh-Token-Transport";
    private static final String PATH = "/api/auth";

    @Value("${jwt.refresh-expiration-days:30}")
    private long expirationDays;

    /** The web client (it wants the cookie instead of the token in the body). */
    public boolean requested(HttpServletRequest request) {
        return "cookie".equalsIgnoreCase(request.getHeader(TRANSPORT_HEADER));
    }

    public void set(HttpServletRequest request, HttpServletResponse response, String token) {
        response.addHeader(HttpHeaders.SET_COOKIE, cookie(request, token, Duration.ofDays(expirationDays)).toString());
    }

    public void clear(HttpServletRequest request, HttpServletResponse response) {
        response.addHeader(HttpHeaders.SET_COOKIE, cookie(request, "", Duration.ZERO).toString());
    }

    /** The cookie's token, only for a request that sent the transport header. */
    public String read(HttpServletRequest request) {
        if (!requested(request) || request.getCookies() == null) {
            return null;
        }
        for (Cookie cookie : request.getCookies()) {
            if (NAME.equals(cookie.getName()) && !cookie.getValue().isBlank()) {
                return cookie.getValue();
            }
        }
        return null;
    }

    private static ResponseCookie cookie(HttpServletRequest request, String value, Duration maxAge) {
        // Secure on HTTPS (production, behind Traefik); local Docker runs on plain http.
        boolean secure = request.isSecure() || "https".equalsIgnoreCase(request.getHeader("X-Forwarded-Proto"));
        return ResponseCookie.from(NAME, value)
                .httpOnly(true)
                .secure(secure)
                .sameSite("Strict")
                .path(PATH)
                .maxAge(maxAge)
                .build();
    }
}

package com.bcube.bookingservice.security;

import jakarta.servlet.http.HttpServletRequest;
import org.springframework.stereotype.Component;

/**
 * The visitor's IP for the per-IP abuse guard: the LAST X-Forwarded-For entry, which our own
 * nearest proxy appended (production: Traefik, fed the real IP by the Hetzner LB via PROXY
 * protocol, replaces the header; local: the frontend's nginx appends to it). Earlier entries come
 * from the visitor and can be anything. Without the header: the socket address.
 */
@Component
public class ClientIpResolver {
    public String resolve(HttpServletRequest request) {
        String forwardedFor = request.getHeader("X-Forwarded-For");
        if (forwardedFor != null && !forwardedFor.isBlank()) {
            String[] hops = forwardedFor.split(",");
            String last = hops[hops.length - 1].trim();
            if (!last.isEmpty()) {
                return last;
            }
        }
        return request.getRemoteAddr();
    }
}

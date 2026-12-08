package com.bcube.security;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.security.core.Authentication;
import org.springframework.security.core.context.SecurityContextHolder;
import org.springframework.security.oauth2.server.resource.authentication.JwtAuthenticationToken;

import java.util.concurrent.ExecutorService;
import java.util.concurrent.Executors;

/**
 * Records what admins change (studios, users, refunds, vouchers, incidents, bookings of others).
 * The acting admin is read from the current request's token. Stored in the background: a slow or
 * unreachable log never slows down or fails the action it describes.
 */
public class AuditLog {

    private static final Logger log = LoggerFactory.getLogger(AuditLog.class);

    private final AuditSink sink;
    private final ExecutorService executor = Executors.newVirtualThreadPerTaskExecutor();

    public AuditLog(AuditSink sink) {
        this.sink = sink;
    }

    public void record(String action, String targetType, Object targetId, String summary) {
        AuditEvent event = new AuditEvent(currentUserId(), action, targetType,
                targetId == null ? null : String.valueOf(targetId), summary);
        log.info("Audit: {} {} {} durch {}", action, targetType, event.targetId(), event.actorId());
        executor.execute(() -> sink.store(event));
    }

    private static Long currentUserId() {
        Authentication authentication = SecurityContextHolder.getContext().getAuthentication();
        if (authentication instanceof JwtAuthenticationToken jwt) {
            String userId = jwt.getToken().getClaimAsString("userId");
            return userId == null ? null : Long.valueOf(userId);
        }
        return null;
    }
}

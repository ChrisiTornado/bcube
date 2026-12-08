package com.bcube.userservice.service.impl;

import com.bcube.security.AuditEvent;
import com.bcube.security.AuditSink;
import com.bcube.userservice.persistance.entity.AuditEventEntity;
import com.bcube.userservice.persistance.repository.AuditEventRepository;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Component;

import java.time.Instant;

/** user-service keeps the audit log: its own events and those the other services send. */
@Slf4j
@Component
@RequiredArgsConstructor
public class DbAuditSink implements AuditSink {

    private final AuditEventRepository repository;

    @Override
    public void store(AuditEvent event) {
        try {
            repository.save(AuditEventEntity.builder()
                    .createdAt(Instant.now())
                    .actorId(event.actorId())
                    .action(cut(event.action(), 50))
                    .targetType(cut(event.targetType(), 30))
                    .targetId(cut(event.targetId(), 50))
                    .summary(cut(event.summary() == null ? event.action() : event.summary(), 500))
                    .build());
        } catch (RuntimeException e) {
            log.warn("Audit-Eintrag nicht gespeichert ({}): {}", event.action(), e.getMessage());
        }
    }

    private static String cut(String value, int max) {
        return value == null || value.length() <= max ? value : value.substring(0, max);
    }
}

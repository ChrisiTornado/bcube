package com.bcube.userservice.controller;

import com.bcube.security.AuditEvent;
import com.bcube.userservice.persistance.entity.AuditEventEntity;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.AuditEventRepository;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.impl.DbAuditSink;
import com.bcube.userservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.data.domain.Page;
import org.springframework.data.domain.PageRequest;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;

import java.time.Instant;
import java.util.Map;
import java.util.Objects;
import java.util.function.Function;
import java.util.stream.Collectors;

/**
 * The audit log: services send admin actions to {@code /internal/audit} (internal key only), admins
 * read them at {@code /api/admin/audit} (newest first).
 */
@RestController
@RequiredArgsConstructor
public class AuditController {

    private final DbAuditSink sink;
    private final AuditEventRepository repository;
    private final UserRepository userRepository;

    @PostMapping("/internal/audit")
    public ResponseEntity<Void> store(@RequestBody AuditEvent event) {
        sink.store(event);
        return ResponseEntity.noContent().build();
    }

    /** @param actorName the admin's name or email; null for a deleted account or a job */
    public record AuditEntry(Long id, Instant createdAt, Long actorId, String actorName, String action,
                             String targetType, String targetId, String summary) {
    }

    @GetMapping("/api/admin/audit")
    public ResponseEntity<ApiResponse<Page<AuditEntry>>> list(@RequestParam(defaultValue = "0") int page,
                                                              @RequestParam(defaultValue = "20") int size) {
        Page<AuditEventEntity> events = repository.findAllByOrderByCreatedAtDescIdDesc(PageRequest.of(page, Math.min(size, 100)));
        Map<Long, User> actors = userRepository.findAllById(events.stream().map(AuditEventEntity::getActorId)
                        .filter(Objects::nonNull).distinct().toList())
                .stream().collect(Collectors.toMap(User::getId, Function.identity()));
        Page<AuditEntry> entries = events.map(e -> new AuditEntry(e.getId(), e.getCreatedAt(), e.getActorId(),
                nameOf(actors.get(e.getActorId())), e.getAction(), e.getTargetType(), e.getTargetId(), e.getSummary()));
        return ResponseEntity.ok(new ApiResponse<>("Protokoll geladen", entries));
    }

    private static String nameOf(User user) {
        if (user == null) {
            return null;
        }
        String name = ((user.getFirstName() == null ? "" : user.getFirstName()) + " "
                + (user.getLastName() == null ? "" : user.getLastName())).trim();
        return name.isEmpty() ? user.getEmail() : name;
    }
}

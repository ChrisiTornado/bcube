package com.bcube.studioservice.controller;

import org.springframework.web.bind.annotation.RequestBody;

import org.springframework.web.bind.annotation.PathVariable;

import org.springframework.web.bind.annotation.PostMapping;

import com.bcube.studioservice.client.AccessClient;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import com.bcube.studioservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestClientException;
import org.springframework.web.server.ResponseStatusException;

import java.util.*;

/**
 * The admin's "Schlösser" page: every Nuki lock with its state, battery and codes, and the cubes
 * that use it. A cube's lock that Nuki doesn't know shows up too (a typo in the cube).
 */
@RestController
@RequiredArgsConstructor
@RequestMapping("/api/admin/studios/locks")
public class AdminLockController {

    private final AccessClient accessClient;
    private final StudioRepository studioRepository;
    private final com.bcube.security.AuditLog auditLog;

    /** Why the door is opened (kept in the audit log), e.g. "Code geht nicht, Buchung #42". */
    public record OpenLockRequest(
            @jakarta.validation.constraints.NotBlank(message = "Bitte gib einen Grund an")
            @jakarta.validation.constraints.Size(max = 300, message = "Der Grund darf höchstens 300 Zeichen haben")
            String reason) {
    }

    /**
     * Opens a lock's door now (someone stands outside and the code does not work). Only admins;
     * every opening is in the audit log with its reason.
     */
    @PostMapping("/{smartlockId}/open")
    public ResponseEntity<ApiResponse<Map<String, Boolean>>> open(@PathVariable Long smartlockId,
                                                                  @jakarta.validation.Valid @RequestBody OpenLockRequest request) {
        boolean mock;
        try {
            mock = accessClient.openLock(smartlockId);
        } catch (RestClientException e) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "Die Tür konnte nicht geöffnet werden. Ist das Schloss online?");
        }
        String cubes = studioRepository.findAll().stream()
                .filter(studio -> smartlockId.equals(studio.getSmartlockId()))
                .map(Studio::getName).reduce((a, b) -> a + ", " + b).orElse("Smartlock " + smartlockId);
        auditLog.record("LOCK_OPENED", "LOCK", smartlockId, "Tür von „" + cubes + "“ aus der Ferne geöffnet: " + request.reason().trim()
                + (mock ? " (Testmodus, nicht wirklich geöffnet)" : ""));
        return ResponseEntity.ok(new ApiResponse<>(mock ? "Testmodus: Nuki ist ausgeschaltet, die Tür wurde nicht wirklich geöffnet" : "Tür geöffnet",
                Map.of("mock", mock)));
    }

    public record CubeRef(Long id, String name, boolean active) {
    }

    @GetMapping
    @SuppressWarnings("unchecked")
    public ResponseEntity<ApiResponse<Map<String, Object>>> locks() {
        Map<Long, List<CubeRef>> cubesByLock = new HashMap<>();
        for (Studio studio : studioRepository.findAll()) {
            cubesByLock.computeIfAbsent(studio.getSmartlockId(), id -> new ArrayList<>())
                    .add(new CubeRef(studio.getId(), studio.getName(), studio.isActive()));
        }
        Map<String, Object> overview;
        try {
            overview = new LinkedHashMap<>(accessClient.lockOverview(cubesByLock.keySet()));
        } catch (RestClientException e) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "Schlösser sind gerade nicht abrufbar");
        }
        List<Map<String, Object>> locks = new ArrayList<>();
        for (Object entry : (List<Object>) overview.getOrDefault("locks", List.of())) {
            Map<String, Object> lock = new LinkedHashMap<>((Map<String, Object>) entry);
            Long id = lock.get("smartlockId") instanceof Number n ? n.longValue() : null;
            lock.put("cubes", cubesByLock.getOrDefault(id, List.of()));
            locks.add(lock);
        }
        overview.put("locks", locks);
        return ResponseEntity.ok(new ApiResponse<>("Schlösser geladen", overview));
    }
}

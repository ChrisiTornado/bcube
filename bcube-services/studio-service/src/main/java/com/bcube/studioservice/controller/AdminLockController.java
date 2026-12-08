package com.bcube.studioservice.controller;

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

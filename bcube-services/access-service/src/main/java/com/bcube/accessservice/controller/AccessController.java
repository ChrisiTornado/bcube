package com.bcube.accessservice.controller;

import java.util.Map;

import java.util.List;
import org.springframework.web.bind.annotation.RequestParam;
import com.bcube.accessservice.service.impl.LockStatusService;import com.bcube.accessservice.service.AccessService;
import com.bcube.accessservice.service.dto.request.AccessRequest;
import com.bcube.accessservice.service.dto.response.AccessCodeResponse;
import com.bcube.accessservice.service.dto.response.ApiResponse;
import com.bcube.accessservice.service.dto.response.StornoResponse;
import jakarta.validation.Valid;
import lombok.RequiredArgsConstructor;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.*;


/**
 * Every endpoint here manages real Nuki smart-lock access codes keyed by bookingId. There is no
 * per-user ownership to check on this side (access-service doesn't know who a booking belongs to),
 * so these routes are restricted to the one legitimate caller - booking-service, which already
 * verified the requesting user owns the booking before calling here - via the shared X-Internal-Key
 * secret instead of accepting any authenticated end-user's JWT. Under /internal/**, so
 * bcube-security's InternalKeyFilter and its ROLE_INTERNAL rule protect it.
 */
@RestController
@RequiredArgsConstructor
@RequestMapping("/internal/access")
public class AccessController {
    private final AccessService accessService;
    private final LockStatusService lockStatusService;
    private final com.bcube.accessservice.service.nuki.NukiService nukiService;

    /** studio-service's lock page: Nuki's locks, plus [ids] (the cubes' locks) in any case. */
    @GetMapping("/smartlocks")
    public ResponseEntity<ApiResponse<LockStatusService.Overview>> smartlocks(@RequestParam(required = false) List<Long> ids) {
        return ResponseEntity.ok(new ApiResponse<>("Schlösser geladen", lockStatusService.overview(ids == null ? List.of() : ids)));
    }

    /** studio-service, before a lock is added. In mock mode there is nothing to ask: every id passes. */
    @GetMapping("/smartlocks/{smartlockId}")
    public ResponseEntity<ApiResponse<Map<String, Boolean>>> smartlock(@PathVariable Long smartlockId) {
        boolean exists = nukiService.isMock() || nukiService.smartlockExists(smartlockId);
        return ResponseEntity.ok(new ApiResponse<>("Schloss geprüft", Map.of("exists", exists)));
    }

    /** studio-service, for an admin: opens the door of this lock now. "mock": nothing was really opened. */
    @PostMapping("/smartlocks/{smartlockId}/open")
    public ResponseEntity<ApiResponse<Map<String, Boolean>>> openLock(@PathVariable Long smartlockId) {
        nukiService.openLock(smartlockId);
        return ResponseEntity.ok(new ApiResponse<>("Tür geöffnet", Map.of("mock", nukiService.isMock())));
    }

    @PostMapping
    public ResponseEntity<ApiResponse<AccessCodeResponse>> createPermission(
            @Valid @RequestBody AccessRequest request
    ) {
        AccessCodeResponse response = accessService.createPermission(request);
        return ResponseEntity.ok(new ApiResponse<>("Code erfolgreich gesendet", response));
    }

    @DeleteMapping("/{id}")
    public ResponseEntity<ApiResponse<StornoResponse>> deletePermission(
            @PathVariable Long id
    ) {
        StornoResponse response = accessService.deletePermission(id);
        return ResponseEntity.ok(new ApiResponse<>("Code erfolgreich gelöscht", response));
    }

    /** booking-service asks while a booking runs: has the code been entered at the door? */
    @GetMapping("/{id}/entry")
    public ResponseEntity<ApiResponse<java.util.Map<String, java.time.Instant>>> entry(@PathVariable Long id) {
        java.util.Map<String, java.time.Instant> body = new java.util.HashMap<>();
        body.put("usedAt", accessService.getFirstEntry(id));
        return ResponseEntity.ok(new ApiResponse<>("Zutritt geprüft", body));
    }

    @GetMapping("/{id}")
    public ResponseEntity<ApiResponse<AccessCodeResponse>> readPermission(
            @PathVariable Long id
    ) {
        AccessCodeResponse response = accessService.getAccessCode(id);
        return ResponseEntity.ok(new ApiResponse<>("Code erfolgreich gesendet", response));
    }
}

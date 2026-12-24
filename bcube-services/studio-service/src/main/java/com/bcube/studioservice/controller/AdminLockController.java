package com.bcube.studioservice.controller;

import org.springframework.web.bind.annotation.RequestBody;

import org.springframework.web.bind.annotation.PathVariable;

import org.springframework.web.bind.annotation.PostMapping;

import com.bcube.studioservice.client.AccessClient;
import com.bcube.studioservice.client.BookingClient;
import com.bcube.studioservice.persistance.entity.SpareLock;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.SpareLockRepository;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import com.bcube.studioservice.service.dto.response.ApiResponse;
import lombok.RequiredArgsConstructor;
import org.springframework.http.HttpStatus;
import org.springframework.http.ResponseEntity;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.client.RestClientException;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.RequestHeader;
import org.springframework.web.server.ResponseStatusException;

import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.PutMapping;
import java.util.Objects;
import java.util.HashSet;
import java.util.Set;
import java.util.stream.Collectors;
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
    private final BookingClient bookingClient;
    private final SpareLockRepository spareLocks;

    /** A lock and the one cube it is mounted at. The upper limit keeps the id exact in the browser. */
    public record AddLockRequest(
            @jakarta.validation.constraints.NotNull(message = "Smartlock-ID ist erforderlich")
            @jakarta.validation.constraints.Positive(message = "Die Smartlock-ID ist eine positive Zahl")
            @jakarta.validation.constraints.Max(value = 9007199254740991L, message = "Die Smartlock-ID ist zu lang")
            Long smartlockId,
            @jakarta.validation.constraints.NotNull(message = "Bitte wähle einen Cube")
            Long studioId) {
    }

    /**
     * Puts a new or spare lock on a cube that has none. With Nuki switched on, the id must exist there. Upcoming
     * bookings of the cube (after a lock was replaced) move to the new lock first.
     */
    @PostMapping
    public ResponseEntity<ApiResponse<Void>> add(@jakarta.validation.Valid @RequestBody AddLockRequest request,
                                                 @RequestHeader("Authorization") String authorizationHeader) {
        Long smartlockId = request.smartlockId();
        Studio cube = studioRepository.findById(request.studioId())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Diesen Cube gibt es nicht"));
        if (cube.getSmartlockId() != null) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Dieser Cube hat schon ein Schloss");
        }
        if (studioRepository.existsBySmartlockId(smartlockId)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Dieses Schloss gehört schon zu einem Cube");
        }
        requireKnownToNuki(smartlockId);
        bookingClient.moveBookingsToSmartlock(cube.getId(), smartlockId, authorizationHeader.replace("Bearer ", ""));
        cube.setSmartlockId(smartlockId);
        studioRepository.save(cube);
        spareLocks.deleteById(smartlockId);
        auditLog.record("LOCK_ADDED", "LOCK", smartlockId, "Schloss zu „" + cube.getName() + "“ hinzugefügt");
        return ResponseEntity.ok(new ApiResponse<>("Schloss hinzugefügt", null));
    }

    /** A lock's new id and cube; no cube = it becomes a spare. */
    public record UpdateLockRequest(
            @jakarta.validation.constraints.NotNull(message = "Smartlock-ID ist erforderlich")
            @jakarta.validation.constraints.Positive(message = "Die Smartlock-ID ist eine positive Zahl")
            @jakarta.validation.constraints.Max(value = 9007199254740991L, message = "Die Smartlock-ID ist zu lang")
            Long smartlockId,
            Long studioId) {
    }

    /**
     * Corrects a lock's id or moves it to another cube without a lock (or to none). A new id is
     * checked with Nuki like an added one; the cube's upcoming bookings move to the lock first.
     */
    @PutMapping("/{smartlockId}")
    @Transactional
    public ResponseEntity<ApiResponse<Void>> update(@PathVariable("smartlockId") Long oldId,
                                                    @jakarta.validation.Valid @RequestBody UpdateLockRequest request,
                                                    @RequestHeader("Authorization") String authorizationHeader) {
        Long newId = request.smartlockId();
        Studio current = studioRepository.findBySmartlockId(oldId).orElse(null);
        if (current == null && !spareLocks.existsById(oldId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Dieses Schloss gibt es nicht");
        }
        Studio target = null;
        if (request.studioId() != null) {
            target = studioRepository.findById(request.studioId())
                    .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Diesen Cube gibt es nicht"));
            if (target.getSmartlockId() != null && !target.getSmartlockId().equals(oldId)) {
                throw new ResponseStatusException(HttpStatus.CONFLICT, "Dieser Cube hat schon ein Schloss");
            }
        }
        boolean newNumber = !newId.equals(oldId);
        boolean newCube = !Objects.equals(current == null ? null : current.getId(), request.studioId());
        if (!newNumber && !newCube) {
            return ResponseEntity.ok(new ApiResponse<>("Schloss gespeichert", null));
        }
        if (newNumber) {
            if (studioRepository.existsBySmartlockId(newId) || spareLocks.existsById(newId)) {
                throw new ResponseStatusException(HttpStatus.CONFLICT, "Ein Schloss mit dieser ID gibt es schon");
            }
            requireKnownToNuki(newId);
        }
        if (target != null) {
            bookingClient.moveBookingsToSmartlock(target.getId(), newId, authorizationHeader.replace("Bearer ", ""));
        }
        // Off the old cube first: the id is unique, also within one transaction.
        if (current != null && newCube) {
            current.setSmartlockId(null);
            studioRepository.saveAndFlush(current);
        }
        spareLocks.deleteById(oldId);
        if (target == null) {
            spareLocks.save(new SpareLock(newId));
        } else {
            target.setSmartlockId(newId);
            studioRepository.save(target);
        }
        auditLog.record("LOCK_CHANGED", "LOCK", newId, "Schloss geändert"
                + (newNumber ? ", ID " + oldId + " → " + newId : "")
                + (newCube ? ", " + (target == null ? "keinem Cube zugewiesen" : "jetzt an „" + target.getName() + "“") : ""));
        return ResponseEntity.ok(new ApiResponse<>("Schloss gespeichert", null));
    }

    private void requireKnownToNuki(Long smartlockId) {
        boolean exists;
        try {
            exists = accessClient.lockExists(smartlockId);
        } catch (RestClientException e) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "Das Schloss konnte nicht geprüft werden. Bitte versuche es später noch einmal");
        }
        if (!exists) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Nuki kennt kein Schloss mit dieser ID");
        }
    }

    /** Takes the lock off its cube, which cannot be booked until it has one again. The lock stays, as a spare. */
    @PostMapping("/{smartlockId}/unassign")
    public ResponseEntity<ApiResponse<Void>> unassign(@PathVariable Long smartlockId) {
        Studio cube = studioRepository.findBySmartlockId(smartlockId)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Dieses Schloss gehört zu keinem Cube"));
        cube.setSmartlockId(null);
        studioRepository.save(cube);
        spareLocks.save(new SpareLock(smartlockId));
        auditLog.record("LOCK_UNASSIGNED", "LOCK", smartlockId, "Schloss von „" + cube.getName() + "“ getrennt");
        return ResponseEntity.ok(new ApiResponse<>("Zuweisung aufgehoben", null));
    }

    /** Deletes a lock that is on no cube. */
    @DeleteMapping("/{smartlockId}")
    public ResponseEntity<ApiResponse<Void>> delete(@PathVariable Long smartlockId) {
        if (studioRepository.existsBySmartlockId(smartlockId)) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Dieses Schloss ist einem Cube zugewiesen. Hebe zuerst die Zuweisung auf");
        }
        if (!spareLocks.existsById(smartlockId)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Dieses Schloss gibt es nicht");
        }
        spareLocks.deleteById(smartlockId);
        auditLog.record("LOCK_DELETED", "LOCK", smartlockId, "Schloss gelöscht");
        return ResponseEntity.ok(new ApiResponse<>("Schloss gelöscht", null));
    }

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
        List<CubeRef> freeCubes = new ArrayList<>();
        for (Studio studio : studioRepository.findAll()) {
            if (studio.getSmartlockId() == null) {
                freeCubes.add(new CubeRef(studio.getId(), studio.getName(), studio.isActive()));
                continue;
            }
            cubesByLock.computeIfAbsent(studio.getSmartlockId(), id -> new ArrayList<>())
                    .add(new CubeRef(studio.getId(), studio.getName(), studio.isActive()));
        }
        Set<Long> spare = spareLocks.findAll().stream().map(SpareLock::getSmartlockId).collect(Collectors.toSet());
        Set<Long> ids = new HashSet<>(cubesByLock.keySet());
        ids.addAll(spare);
        Map<String, Object> overview;
        try {
            overview = new LinkedHashMap<>(accessClient.lockOverview(ids));
        } catch (RestClientException e) {
            throw new ResponseStatusException(HttpStatus.BAD_GATEWAY, "Schlösser sind gerade nicht abrufbar");
        }
        List<Map<String, Object>> locks = new ArrayList<>();
        for (Object entry : (List<Object>) overview.getOrDefault("locks", List.of())) {
            Map<String, Object> lock = new LinkedHashMap<>((Map<String, Object>) entry);
            Long id = lock.get("smartlockId") instanceof Number n ? n.longValue() : null;
            lock.put("cubes", cubesByLock.getOrDefault(id, List.of()));
            lock.put("spare", spare.contains(id));
            locks.add(lock);
        }
        overview.put("locks", locks);
        overview.put("freeCubes", freeCubes);
        return ResponseEntity.ok(new ApiResponse<>("Schlösser geladen", overview));
    }
}

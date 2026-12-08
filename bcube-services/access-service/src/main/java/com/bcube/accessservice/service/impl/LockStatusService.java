package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.persistance.repository.AccessRepository;
import com.bcube.accessservice.service.nuki.NukiService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClientException;

import java.time.Instant;
import java.util.*;

/** The locks for the admin's "Schlösser" page: Nuki's view of them plus our codes on each. */
@Slf4j
@Service
@RequiredArgsConstructor
public class LockStatusService {

    private final NukiService nukiService;
    private final AccessRepository accessRepository;

    /**
     * @param known      false: Nuki doesn't know this id (typo in a cube, or another account)
     * @param state      German, e.g. "Verriegelt"; null when unknown (mock mode, Nuki unreachable)
     * @param online     false: the lock has no connection to Nuki (codes can't reach it)
     */
    public record LockStatus(Long smartlockId, String name, boolean known, String state, Boolean online,
                             Boolean batteryCritical, Integer batteryCharge, Boolean doorOpen,
                             long activeCodes, long pendingRemovals, long failedRemovals) {
    }

    public record Overview(boolean mock, boolean nukiReachable, List<LockStatus> locks) {
    }

    /** Every lock of the Nuki account, plus [requiredIds] (the cubes' locks) even when Nuki lacks them. */
    public Overview overview(Collection<Long> requiredIds) {
        Instant now = Instant.now();
        Map<Long, Long> active = counts(accessRepository.countActiveCodesByLock(now));
        Map<Long, Long> pending = counts(accessRepository.countPendingRemovalsByLock(now));
        Map<Long, Long> givenUp = counts(accessRepository.countGivenUpRemovalsByLock());

        boolean reachable = true;
        List<Map<String, Object>> nukiLocks = List.of();
        try {
            nukiLocks = nukiService.listSmartlocks();
        } catch (RestClientException e) {
            reachable = false;
            log.warn("Nuki-Schlösser nicht abrufbar: {}", e.getMessage());
        }

        Map<Long, LockStatus> result = new TreeMap<>();
        for (Map<String, Object> lock : nukiLocks) {
            Long id = asLong(lock.get("smartlockId"));
            if (id == null) {
                continue;
            }
            Map<?, ?> state = lock.get("state") instanceof Map<?, ?> m ? m : Map.of();
            Integer serverState = asInt(lock.get("serverState"));
            Integer doorState = asInt(state.get("doorState"));
            result.put(id, new LockStatus(id, (String) lock.get("name"), true,
                    stateText(asInt(state.get("state"))),
                    serverState == null ? null : serverState == 0,
                    state.get("batteryCritical") instanceof Boolean b ? b : null,
                    asInt(state.get("batteryCharge")),
                    doorState == null || doorState < 2 || doorState > 3 ? null : doorState == 3,
                    active.getOrDefault(id, 0L), pending.getOrDefault(id, 0L), givenUp.getOrDefault(id, 0L)));
        }
        Set<Long> ids = new TreeSet<>(requiredIds);
        ids.addAll(active.keySet());
        ids.addAll(givenUp.keySet());
        boolean nukiAnswered = reachable && !nukiService.isMock();
        for (Long id : ids) {
            result.putIfAbsent(id, new LockStatus(id, null, !nukiAnswered, null, null, null, null, null,
                    active.getOrDefault(id, 0L), pending.getOrDefault(id, 0L), givenUp.getOrDefault(id, 0L)));
        }
        return new Overview(nukiService.isMock(), reachable, new ArrayList<>(result.values()));
    }

    /** Nuki's lock states (Web API "state.state"). */
    private static String stateText(Integer state) {
        if (state == null) {
            return null;
        }
        return switch (state) {
            case 1 -> "Verriegelt";
            case 2 -> "Wird entriegelt";
            case 3, 6 -> "Entriegelt";
            case 4 -> "Wird verriegelt";
            case 5 -> "Falle gezogen";
            case 7 -> "Falle wird gezogen";
            case 254 -> "Motor blockiert";
            default -> "Unbekannt";
        };
    }

    private static Map<Long, Long> counts(List<Object[]> rows) {
        Map<Long, Long> map = new HashMap<>();
        for (Object[] row : rows) {
            map.put(((Number) row[0]).longValue(), ((Number) row[1]).longValue());
        }
        return map;
    }

    private static Long asLong(Object value) {
        return value instanceof Number n ? n.longValue() : null;
    }

    private static Integer asInt(Object value) {
        return value instanceof Number n ? n.intValue() : null;
    }
}

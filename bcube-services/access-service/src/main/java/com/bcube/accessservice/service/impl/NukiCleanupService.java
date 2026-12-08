package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.client.OpsAlertClient;

import com.bcube.accessservice.persistance.entity.AccessPermission;
import com.bcube.accessservice.persistance.repository.AccessRepository;
import com.bcube.accessservice.service.nuki.NukiService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;

/**
 * Removes codes from the Nuki locks that should not be there any more: revoked ones (a storno whose
 * immediate removal failed) and ones past their validity (a keypad holds a limited number of codes).
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class NukiCleanupService {
    private final NukiService nukiService;
    private final AccessRepository accessRepository;
    private final OpsAlertClient opsAlertClient;

    /** A revoked code that still works later on and is stuck this long on the lock: the team is told. */
    static final Duration ALERT_STUCK_AFTER = Duration.ofMinutes(30);

    /** Tries to remove the code from its lock; true on success. The caller saves the row. */
    public boolean removeFromLock(AccessPermission permission) {
        try {
            nukiService.removeSmartKeyCode(permission.getBookingId(), permission.getId(), permission.getSmartLockId());
            permission.setNukiRemovedAt(Instant.now());
            return true;
        } catch (Exception e) {
            log.warn("Zutrittscode für Buchung {} konnte nicht aus Nuki entfernt werden (neuer Versuch folgt): {}",
                    permission.getBookingId(), e.getMessage());
            return false;
        }
    }

    /** How long a failing removal is retried. */
    static final Duration GIVE_UP_AFTER = Duration.ofDays(7);

    @Scheduled(fixedDelayString = "${nuki.cleanup.delay-ms:300000}")
    public void removeStaleCodes() {
        Instant now = Instant.now();
        for (AccessPermission permission : accessRepository.findAllToRemoveFromNuki(now)) {
            if (removeFromLock(permission)) {
                accessRepository.save(permission);
                continue;
            }
            // Due since: the revoke, or the end of its validity.
            Instant due = permission.getRevokeRequestedAt() != null ? permission.getRevokeRequestedAt() : permission.getValidUntil();
            // A cancelled booking's code that would still open the door later: a person must delete it.
            // (An expired code no longer opens anything; that is only housekeeping.)
            boolean stillOpensLater = permission.getValidUntil() != null && permission.getValidUntil().isAfter(now);
            if (permission.getRevokeRequestedAt() != null && stillOpensLater
                    && permission.getRevokeRequestedAt().plus(ALERT_STUCK_AFTER).isBefore(now)) {
                opsAlertClient.send("ACCESS_REVOKE_FAILED", permission.getBookingId(), "Smartlock " + permission.getSmartLockId(),
                        null, "Code nicht aus Nuki entfernbar");
            }
            if (due != null && due.plus(GIVE_UP_AFTER).isBefore(now)) {
                permission.setNukiRemovalGivenUpAt(now);
                accessRepository.save(permission);
                log.error("Zutrittscode für Buchung {} (Smartlock {}) seit {} nicht aus Nuki entfernbar - bitte in der Nuki-App prüfen; kein weiterer Versuch",
                        permission.getBookingId(), permission.getSmartLockId(), due);
                // Only a code that still opens the door needs a person; its own label, so the
                // 6-hour de-duplication of the "stuck" alert above does not swallow it.
                if (stillOpensLater) {
                    opsAlertClient.send("ACCESS_REVOKE_FAILED", permission.getBookingId(),
                            "Smartlock " + permission.getSmartLockId() + " (keine weiteren Versuche)",
                            null, "Seit " + due + " nicht entfernbar, keine weiteren Versuche");
                }
            }
        }
    }
}

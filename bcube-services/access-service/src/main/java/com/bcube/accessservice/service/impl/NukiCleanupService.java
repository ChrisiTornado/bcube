package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.persistance.entity.AccessPermission;
import com.bcube.accessservice.persistance.repository.AccessRepository;
import com.bcube.accessservice.service.nuki.NukiService;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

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

    @Scheduled(fixedDelayString = "${nuki.cleanup.delay-ms:300000}")
    public void removeStaleCodes() {
        for (AccessPermission permission : accessRepository.findAllToRemoveFromNuki(Instant.now())) {
            if (removeFromLock(permission)) {
                accessRepository.save(permission);
            }
        }
    }
}

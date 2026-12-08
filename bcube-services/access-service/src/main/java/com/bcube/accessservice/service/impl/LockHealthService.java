package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.client.OpsAlertClient;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.scheduling.annotation.Scheduled;
import org.springframework.stereotype.Service;

import java.util.List;

/**
 * Looks at the locks every few hours and tells the team when a battery is almost empty: with an
 * empty battery no code opens the door. user-service sends the same alert at most every 6 hours.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class LockHealthService {
    private final LockStatusService lockStatusService;
    private final OpsAlertClient opsAlertClient;

    @Scheduled(fixedDelayString = "${nuki.health.delay-ms:21600000}", initialDelayString = "${nuki.health.initial-delay-ms:300000}")
    public void checkLocks() {
        LockStatusService.Overview overview = lockStatusService.overview(List.of());
        if (overview.mock() || !overview.nukiReachable()) {
            return;
        }
        for (LockStatusService.LockStatus lock : overview.locks()) {
            if (Boolean.TRUE.equals(lock.batteryCritical())) {
                String name = lock.name() != null ? lock.name() : "Smartlock " + lock.smartlockId();
                String charge = lock.batteryCharge() == null ? "kritisch" : lock.batteryCharge() + " %";
                opsAlertClient.send("LOCK_BATTERY_CRITICAL", null, name, null, "Akku " + charge);
            }
        }
    }
}

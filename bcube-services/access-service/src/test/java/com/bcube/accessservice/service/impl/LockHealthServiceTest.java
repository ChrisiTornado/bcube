package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.client.OpsAlertClient;
import org.junit.jupiter.api.Test;

import java.util.List;

import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class LockHealthServiceTest {
    private final LockStatusService status = mock(LockStatusService.class);
    private final OpsAlertClient alerts = mock(OpsAlertClient.class);
    private final LockHealthService health = new LockHealthService(status, alerts);

    private static LockStatusService.LockStatus lock(long id, String name, Boolean critical, Integer charge) {
        return new LockStatusService.LockStatus(id, name, true, "Verriegelt", true, critical, charge, false, 0, 0, 0);
    }

    @Test
    void anAlmostEmptyBatteryAlertsTheTeam() {
        when(status.overview(any())).thenReturn(new LockStatusService.Overview(false, true,
                List.of(lock(1, "Cube Neubau", true, 8), lock(2, "Cube Hbf", false, 80))));

        health.checkLocks();

        verify(alerts).send("LOCK_BATTERY_CRITICAL", null, "Cube Neubau", null, "Akku 8 %");
        verifyNoMoreInteractions(alerts);
    }

    @Test
    void inMockModeOrWithoutNukiNothingIsSent() {
        when(status.overview(any())).thenReturn(new LockStatusService.Overview(true, true, List.of(lock(1, "A", true, 5))));
        health.checkLocks();
        when(status.overview(any())).thenReturn(new LockStatusService.Overview(false, false, List.of(lock(1, "A", true, 5))));
        health.checkLocks();

        verifyNoInteractions(alerts);
    }
}

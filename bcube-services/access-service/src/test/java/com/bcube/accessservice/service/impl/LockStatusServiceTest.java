package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.persistance.repository.AccessRepository;
import com.bcube.accessservice.service.nuki.NukiService;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.RestClientException;

import java.util.List;
import java.util.Map;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.when;

/** The admin's lock overview: Nuki's view plus our codes, and the cubes' locks Nuki lacks. */
class LockStatusServiceTest {

    private final NukiService nuki = mock(NukiService.class);
    private final AccessRepository access = mock(AccessRepository.class);
    private final LockStatusService service = new LockStatusService(nuki, access);

    private static List<Object[]> rows(long lock, long count) {
        List<Object[]> rows = new java.util.ArrayList<>();
        rows.add(new Object[]{lock, count});
        return rows;
    }

    @Test
    void nukiStateAndOurCodesTogetherAndAnUnknownLockOfACubeFlagged() {
        when(access.countActiveCodesByLock(any())).thenReturn(rows(42L, 2L));
        when(access.countPendingRemovalsByLock(any())).thenReturn(List.of());
        when(access.countGivenUpRemovalsByLock()).thenReturn(rows(42L, 1L));
        when(nuki.listSmartlocks()).thenReturn(List.of(Map.of(
                "smartlockId", 42, "name", "Haupteingang", "serverState", 0,
                "state", Map.of("state", 1, "batteryCritical", true, "batteryCharge", 12, "doorState", 2))));

        LockStatusService.Overview overview = service.overview(List.of(42L, 7L));

        assertThat(overview.nukiReachable()).isTrue();
        assertThat(overview.locks()).hasSize(2);
        LockStatusService.LockStatus unknown = overview.locks().get(0);
        assertThat(unknown.smartlockId()).isEqualTo(7L);
        assertThat(unknown.known()).isFalse();
        LockStatusService.LockStatus main = overview.locks().get(1);
        assertThat(main).isEqualTo(new LockStatusService.LockStatus(42L, "Haupteingang", true, "Verriegelt", true,
                true, 12, false, 2, 0, 1));
    }

    @Test
    void nukiUnreachableStillShowsOurLocksWithoutJudgingThem() {
        when(access.countActiveCodesByLock(any())).thenReturn(List.of());
        when(access.countPendingRemovalsByLock(any())).thenReturn(List.of());
        when(access.countGivenUpRemovalsByLock()).thenReturn(List.of());
        when(nuki.listSmartlocks()).thenThrow(new RestClientException("timeout"));

        LockStatusService.Overview overview = service.overview(List.of(42L));

        assertThat(overview.nukiReachable()).isFalse();
        assertThat(overview.locks().getFirst().known()).isTrue();
        assertThat(overview.locks().getFirst().state()).isNull();
    }
}

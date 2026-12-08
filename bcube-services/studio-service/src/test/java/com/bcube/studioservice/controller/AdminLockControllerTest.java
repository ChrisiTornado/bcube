package com.bcube.studioservice.controller;

import com.bcube.security.AuditLog;
import com.bcube.studioservice.client.AccessClient;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class AdminLockControllerTest {
    private final AccessClient access = mock(AccessClient.class);
    private final StudioRepository studios = mock(StudioRepository.class);
    private final AuditLog audit = mock(AuditLog.class);
    private final AdminLockController controller = new AdminLockController(access, studios, audit);

    AdminLockControllerTest() {
        Studio cube = new Studio();
        cube.setName("Cube Neubau");
        cube.setSmartlockId(5L);
        when(studios.findAll()).thenReturn(List.of(cube));
    }

    @Test
    void openingADoorIsLoggedWithTheCubeAndTheReason() {
        var response = controller.open(5L, new AdminLockController.OpenLockRequest(" Code geht nicht, Buchung #42 "));

        verify(access).openLock(5L);
        verify(audit).record(eq("LOCK_OPENED"), eq("LOCK"), eq(5L),
                eq("Tür von „Cube Neubau“ aus der Ferne geöffnet: Code geht nicht, Buchung #42"));
        assertThat(response.getBody().getData()).containsEntry("mock", false);
    }

    @Test
    void inTestModeItSaysTheDoorWasNotReallyOpened() {
        when(access.openLock(5L)).thenReturn(true);

        var response = controller.open(5L, new AdminLockController.OpenLockRequest("Test"));

        assertThat(response.getBody().getMessage()).contains("Testmodus");
        verify(audit).record(any(), any(), any(), contains("Testmodus"));
    }

    @Test
    void anUnreachableLockIsReportedAndNotLogged() {
        when(access.openLock(5L)).thenThrow(new ResourceAccessException("down"));

        assertThatThrownBy(() -> controller.open(5L, new AdminLockController.OpenLockRequest("x")))
                .isInstanceOf(ResponseStatusException.class);
        verifyNoInteractions(audit);
    }
}

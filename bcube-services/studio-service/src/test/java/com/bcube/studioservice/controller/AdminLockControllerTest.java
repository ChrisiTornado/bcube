package com.bcube.studioservice.controller;

import com.bcube.security.AuditLog;
import com.bcube.studioservice.client.AccessClient;
import com.bcube.studioservice.client.BookingClient;
import com.bcube.studioservice.persistance.entity.Studio;
import com.bcube.studioservice.persistance.repository.SpareLockRepository;
import com.bcube.studioservice.persistance.repository.StudioRepository;
import org.junit.jupiter.api.Test;
import org.springframework.web.client.ResourceAccessException;
import org.springframework.web.server.ResponseStatusException;

import java.util.List;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class AdminLockControllerTest {
    private final AccessClient access = mock(AccessClient.class);
    private final StudioRepository studios = mock(StudioRepository.class);
    private final AuditLog audit = mock(AuditLog.class);
    private final BookingClient bookings = mock(BookingClient.class);
    private final SpareLockRepository spares = mock(SpareLockRepository.class);
    private final AdminLockController controller = new AdminLockController(access, studios, audit, bookings, spares);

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

    @Test
    void aLockNukiKnowsIsAddedToAFreeCubeAndTheBookingsMoveToIt() {
        Studio free = new Studio();
        free.setId(2L);
        free.setName("Cube Frei");
        when(studios.findById(2L)).thenReturn(Optional.of(free));
        when(access.lockExists(17000000009L)).thenReturn(true);

        controller.add(new AdminLockController.AddLockRequest(17000000009L, 2L), "Bearer token");

        assertThat(free.getSmartlockId()).isEqualTo(17000000009L);
        verify(bookings).moveBookingsToSmartlock(2L, 17000000009L, "token");
        verify(studios).save(free);
    }

    @Test
    void anUnknownOrTakenLockIsNotAdded() {
        Studio free = new Studio();
        free.setId(2L);
        when(studios.findById(2L)).thenReturn(Optional.of(free));
        when(studios.existsBySmartlockId(5L)).thenReturn(true);

        assertThatThrownBy(() -> controller.add(new AdminLockController.AddLockRequest(5L, 2L), "Bearer t"))
                .hasMessageContaining("gehört schon");
        assertThatThrownBy(() -> controller.add(new AdminLockController.AddLockRequest(6L, 2L), "Bearer t"))
                .hasMessageContaining("Nuki kennt kein Schloss");
        assertThat(free.getSmartlockId()).isNull();
        verifyNoInteractions(bookings, audit);
    }

    @Test
    void onlyALockThatIsOnNoCubeCanBeDeleted() {
        when(studios.existsBySmartlockId(5L)).thenReturn(true);
        when(spares.existsById(7L)).thenReturn(true);

        assertThatThrownBy(() -> controller.delete(5L)).hasMessageContaining("zugewiesen");
        verify(spares, never()).deleteById(5L);

        controller.delete(7L);
        verify(spares).deleteById(7L);
    }

    @Test
    void aLockCanBeSwappedAndTakenOffItsCube() {
        Studio cube = new Studio();
        cube.setId(2L);
        cube.setName("Cube");
        cube.setSmartlockId(5L);
        when(studios.findBySmartlockId(5L)).thenReturn(Optional.of(cube));
        when(studios.findById(2L)).thenReturn(Optional.of(cube));
        when(access.lockExists(8L)).thenReturn(true);

        controller.update(5L, new AdminLockController.UpdateLockRequest(8L, 2L), "Bearer t");
        assertThat(cube.getSmartlockId()).isEqualTo(8L);
        verify(bookings).moveBookingsToSmartlock(2L, 8L, "t");

        when(studios.findBySmartlockId(8L)).thenReturn(Optional.of(cube));
        controller.update(8L, new AdminLockController.UpdateLockRequest(8L, null), "Bearer t");
        assertThat(cube.getSmartlockId()).isNull();
        verify(spares).save(argThat(lock -> lock.getSmartlockId() == 8L));
    }
}

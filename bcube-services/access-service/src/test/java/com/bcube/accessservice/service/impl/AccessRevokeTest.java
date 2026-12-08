package com.bcube.accessservice.service.impl;

import com.bcube.accessservice.persistance.entity.AccessPermission;
import com.bcube.accessservice.persistance.repository.AccessRepository;
import com.bcube.accessservice.service.dto.request.AccessRequest;
import com.bcube.accessservice.service.nuki.NukiService;
import com.bcube.accessservice.utility.CryptoUtil;
import org.junit.jupiter.api.Test;

import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.ArrayList;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class AccessRevokeTest {

    private final NukiService nuki = mock(NukiService.class);
    private final AccessRepository repository = mock(AccessRepository.class);
    private final CryptoUtil crypto = mock(CryptoUtil.class);
    private final com.bcube.accessservice.client.OpsAlertClient alerts = mock(com.bcube.accessservice.client.OpsAlertClient.class);
    private final NukiCleanupService cleanup = new NukiCleanupService(nuki, repository, alerts);
    private final AccessServiceImpl service = new AccessServiceImpl(nuki, repository, crypto, cleanup);
    private final List<AccessPermission> saved = new ArrayList<>();

    AccessRevokeTest() throws Exception {
        when(crypto.encrypt(anyString())).thenReturn("enc");
        when(repository.save(any())).thenAnswer(call -> {
            AccessPermission p = call.getArgument(0);
            if (p.getId() == null) {
                p.setId(100L + saved.size());
            }
            saved.add(p);
            return p;
        });
    }

    private static AccessPermission existing(long id, long lock) {
        AccessPermission p = new AccessPermission();
        p.setId(id);
        p.setBookingId(7L);
        p.setSmartLockId(lock);
        return p;
    }

    @Test
    void aStornoRevokesTheCodeAndRemovesItFromTheLock() {
        AccessPermission code = existing(1L, 5L);
        when(repository.findAllByBookingIdOrderByIdDesc(7L)).thenReturn(List.of(code));
        when(repository.findAllByBookingIdAndRevokeRequestedAtIsNull(7L)).thenReturn(List.of(code));

        service.deletePermission(7L);

        verify(nuki).removeSmartKeyCode(7L, 1L, 5L);
        assertThat(code.getRevokeRequestedAt()).isNotNull();
        assertThat(code.getNukiRemovedAt()).isNotNull();
    }

    @Test
    void whenNukiFailsTheStornoStillWorksAndTheCleanupRetries() {
        AccessPermission code = existing(1L, 5L);
        when(repository.findAllByBookingIdOrderByIdDesc(7L)).thenReturn(List.of(code));
        when(repository.findAllByBookingIdAndRevokeRequestedAtIsNull(7L)).thenReturn(List.of(code));
        doThrow(new RuntimeException("Nuki down")).when(nuki).removeSmartKeyCode(7L, 1L, 5L);

        service.deletePermission(7L);
        assertThat(code.getRevokeRequestedAt()).isNotNull();
        assertThat(code.getNukiRemovedAt()).isNull();

        doNothing().when(nuki).removeSmartKeyCode(7L, 1L, 5L);
        when(repository.findAllToRemoveFromNuki(any())).thenReturn(List.of(code));
        cleanup.removeStaleCodes();
        assertThat(code.getNukiRemovedAt()).isNotNull();
    }

    @Test
    void aNewCodeOnAnotherLockRevokesTheOldOne() {
        AccessPermission old = existing(1L, 5L);
        when(repository.findAllByBookingIdAndRevokeRequestedAtIsNull(7L)).thenReturn(List.of(old));
        Instant from = Instant.now().plus(1, ChronoUnit.HOURS);

        var response = service.createPermission(new AccessRequest(7L, 9L, from.toString(), from.plus(2, ChronoUnit.HOURS).toString()));

        verify(nuki).removeSmartKeyCode(7L, 1L, 5L);
        assertThat(old.getRevokeRequestedAt()).isNotNull();
        AccessPermission fresh = saved.stream().filter(p -> p != old).findFirst().orElseThrow();
        assertThat(fresh.getSmartLockId()).isEqualTo(9L);
        verify(nuki).addSmartKeyCode(eq(7L), eq(fresh.getId()), eq(response.getAccessCode()), eq(9L), any(), any());
        assertThat(response.getValidFrom()).isEqualTo(from);
    }

    @Test
    void whenTheNewCodeCannotBeAddedTheOldOneStaysInTheLock() {
        AccessPermission old = existing(1L, 5L);
        when(repository.findAllByBookingIdAndRevokeRequestedAtIsNull(7L)).thenReturn(List.of(old));
        doThrow(new RuntimeException("Nuki down")).when(nuki).addSmartKeyCode(any(), any(), anyInt(), any(), any(), any());
        Instant from = Instant.now().plus(1, ChronoUnit.HOURS);

        org.assertj.core.api.Assertions.assertThatThrownBy(() ->
                service.createPermission(new AccessRequest(7L, 5L, from.toString(), from.plus(1, ChronoUnit.HOURS).toString())));

        verify(nuki, never()).removeSmartKeyCode(any(), any(), any());
        assertThat(old.getRevokeRequestedAt()).isNull();
    }

    @Test
    void afterSevenDaysOfFailuresTheCleanupGivesUpOnce() {
        AccessPermission code = existing(1L, 5L);
        code.setRevokeRequestedAt(Instant.now().minus(8, ChronoUnit.DAYS));
        when(repository.findAllToRemoveFromNuki(any())).thenReturn(List.of(code));
        doThrow(new RuntimeException("Nuki down")).when(nuki).removeSmartKeyCode(7L, 1L, 5L);

        cleanup.removeStaleCodes();

        assertThat(code.getNukiRemovalGivenUpAt()).isNotNull();
        assertThat(code.getNukiRemovedAt()).isNull();
    }

    @Test
    void aRecentFailureIsRetriedLater() {
        AccessPermission code = existing(1L, 5L);
        code.setRevokeRequestedAt(Instant.now().minus(1, ChronoUnit.HOURS));
        when(repository.findAllToRemoveFromNuki(any())).thenReturn(List.of(code));
        doThrow(new RuntimeException("Nuki down")).when(nuki).removeSmartKeyCode(7L, 1L, 5L);

        cleanup.removeStaleCodes();

        assertThat(code.getNukiRemovalGivenUpAt()).isNull();
    }

    @Test
    void aCancelledCodeThatStillWorksLaterAndIsStuckOnTheLockAlertsTheTeam() {
        AccessPermission code = existing(1L, 5L);
        code.setRevokeRequestedAt(Instant.now().minus(45, ChronoUnit.MINUTES));
        code.setValidUntil(Instant.now().plus(1, ChronoUnit.DAYS));
        when(repository.findAllToRemoveFromNuki(any())).thenReturn(List.of(code));
        doThrow(new RuntimeException("Nuki down")).when(nuki).removeSmartKeyCode(7L, 1L, 5L);

        cleanup.removeStaleCodes();

        verify(alerts).send(eq("ACCESS_REVOKE_FAILED"), eq(7L), any(), any(), any());
    }

    @Test
    void anExpiredCodeOrAFreshRevokeDoesNotAlertYet() {
        AccessPermission expired = existing(1L, 5L);
        expired.setValidUntil(Instant.now().minus(1, ChronoUnit.HOURS));
        AccessPermission fresh = existing(2L, 5L);
        fresh.setRevokeRequestedAt(Instant.now().minus(5, ChronoUnit.MINUTES));
        fresh.setValidUntil(Instant.now().plus(1, ChronoUnit.DAYS));
        when(repository.findAllToRemoveFromNuki(any())).thenReturn(List.of(expired, fresh));
        doThrow(new RuntimeException("Nuki down")).when(nuki).removeSmartKeyCode(any(), any(), any());

        cleanup.removeStaleCodes();

        verifyNoInteractions(alerts);
    }
}

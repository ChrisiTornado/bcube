package com.bcube.userservice.service.impl;

import com.bcube.userservice.persistance.entity.RefreshToken;
import com.bcube.userservice.persistance.repository.RefreshTokenRepository;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;
import org.springframework.web.server.ResponseStatusException;

import java.time.Instant;
import java.util.HashMap;
import java.util.Map;
import java.util.Optional;

import static org.assertj.core.api.Assertions.assertThat;
import static org.assertj.core.api.Assertions.assertThatThrownBy;
import static org.mockito.ArgumentMatchers.*;
import static org.mockito.Mockito.*;

class RefreshTokenServiceTest {

    private final RefreshTokenRepository repository = mock(RefreshTokenRepository.class);
    private final RefreshTokenService service = new RefreshTokenService(repository);
    private final Map<String, RefreshToken> byHash = new HashMap<>();

    RefreshTokenServiceTest() {
        ReflectionTestUtils.setField(service, "expirationDays", 30L);
        when(repository.save(any())).thenAnswer(call -> {
            RefreshToken t = call.getArgument(0);
            byHash.put(t.getTokenHash(), t);
            return t;
        });
        when(repository.findForUpdateByTokenHash(anyString())).thenAnswer(call -> Optional.ofNullable(byHash.get(call.<String>getArgument(0))));
    }

    @Test
    void onlyTheHashIsStoredAndATokenIsReplacedOnUse() {
        String first = service.issue(1L);
        assertThat(byHash).doesNotContainKey(first);

        RefreshTokenService.Rotation rotation = service.rotate(first);

        assertThat(rotation.userId()).isEqualTo(1L);
        assertThat(rotation.refreshToken()).isNotEqualTo(first);
        assertThat(byHash.get(RefreshTokenService.sha256(first)).getRevokedAt()).isNotNull();
    }

    @Test
    void aReusedTokenEndsAllSessionsOfTheUser() {
        String first = service.issue(1L);
        service.rotate(first);

        assertThatThrownBy(() -> service.rotate(first)).isInstanceOf(ResponseStatusException.class);
        verify(repository).revokeAllOfUser(eq(1L), any());
    }

    @Test
    void unknownOrExpiredTokensAreRefused() {
        assertThatThrownBy(() -> service.rotate("nope")).isInstanceOf(ResponseStatusException.class);

        String token = service.issue(1L);
        byHash.get(RefreshTokenService.sha256(token)).setExpiresAt(Instant.now().minusSeconds(1));
        assertThatThrownBy(() -> service.rotate(token)).isInstanceOf(ResponseStatusException.class);
    }

    @Test
    void logoutRevokesTheToken() {
        String token = service.issue(1L);
        service.revoke(token);
        assertThatThrownBy(() -> service.rotate(token)).isInstanceOf(ResponseStatusException.class);
    }
}

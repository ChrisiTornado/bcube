package com.bcube.userservice.alerts;

import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.dto.request.OpsAlertRequest;
import com.bcube.userservice.service.impl.MailService;
import org.junit.jupiter.api.Test;

import java.time.Duration;
import java.time.Instant;
import java.util.List;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

class OpsAlertServiceTest {
    private final MailService mail = mock(MailService.class);
    private final UserRepository users = mock(UserRepository.class);
    private static final Instant NOW = Instant.parse("2027-03-05T10:00:00Z");

    private static OpsAlertRequest alert(OpsAlertKind kind, Long bookingId) {
        OpsAlertRequest alert = new OpsAlertRequest();
        alert.setKind(kind);
        alert.setBookingId(bookingId);
        return alert;
    }

    @Test
    void theSameAlertGoesOutOnceEverySixHours() {
        OpsAlertService alerts = new OpsAlertService(mail, users, List.of("ops@example.com"), List.of());

        assertThat(alerts.raise(alert(OpsAlertKind.ACCESS_CODE_MISSING, 7L), NOW)).isTrue();
        assertThat(alerts.raise(alert(OpsAlertKind.ACCESS_CODE_MISSING, 7L), NOW.plus(Duration.ofHours(5)))).isFalse();
        assertThat(alerts.raise(alert(OpsAlertKind.ACCESS_CODE_MISSING, 8L), NOW)).as("another booking").isTrue();
        assertThat(alerts.raise(alert(OpsAlertKind.REFUND_FAILED, 7L), NOW)).as("another kind").isTrue();
        assertThat(alerts.raise(alert(OpsAlertKind.ACCESS_CODE_MISSING, 7L), NOW.plus(Duration.ofHours(6)))).isTrue();

        verify(mail, times(4)).sendOpsAlertEmails(eq(List.of("ops@example.com")), any());
    }

    @Test
    void withoutConfiguredAddressesItUsesTheIncidentListThenTheAdmins() {
        new OpsAlertService(mail, users, List.of(" "), List.of("incidents@example.com"))
                .raise(alert(OpsAlertKind.LOCK_BATTERY_CRITICAL, null), NOW);
        verify(mail).sendOpsAlertEmails(eq(List.of("incidents@example.com")), any());

        User admin = new User();
        admin.setEmail("admin@example.com");
        when(users.findAllByRole(Role.ADMIN)).thenReturn(List.of(admin));
        new OpsAlertService(mail, users, List.of(), List.of())
                .raise(alert(OpsAlertKind.LOCK_BATTERY_CRITICAL, null), NOW);
        verify(mail).sendOpsAlertEmails(eq(List.of("admin@example.com")), any());
    }

    @Test
    void everyKindHasTextsInBothLanguages() {
        for (OpsAlertKind kind : OpsAlertKind.values()) {
            for (boolean english : new boolean[]{false, true}) {
                OpsAlertTexts texts = OpsAlertTexts.of(kind, english);
                assertThat(List.of(texts.subject(), texts.title(), texts.text(), texts.todo(), texts.badge(), texts.emoji()))
                        .as(kind + (english ? " en" : " de")).allMatch(text -> !text.isBlank());
            }
        }
    }
}

package com.bcube.userservice.controller;

import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.dto.request.IncidentNotificationRequest;
import com.bcube.userservice.service.impl.MailService;
import org.junit.jupiter.api.Test;
import org.springframework.test.util.ReflectionTestUtils;

import java.util.List;

import static org.mockito.ArgumentMatchers.any;
import static org.mockito.ArgumentMatchers.eq;
import static org.mockito.Mockito.*;

/** Incident mails go to bcube.incidents.notify-emails, or to every admin when that is empty. */
class IncidentNotificationTest {
    private final MailService mailService = mock(MailService.class);
    private final UserRepository userRepository = mock(UserRepository.class);
    private final NotificationController controller = new NotificationController(mailService, userRepository, mock(com.bcube.userservice.alerts.OpsAlertService.class));

    private static IncidentNotificationRequest request() {
        IncidentNotificationRequest request = new IncidentNotificationRequest();
        request.setIncidentId(5L);
        request.setStudioName("Cube");
        request.setCustomerName("Max Muster");
        request.setDate("10. Dezember 2026");
        request.setTime("12:00–14:00 Uhr");
        request.setPhase("beim Einchecken");
        request.setDescription("Lampe kaputt");
        return request;
    }

    @Test
    void theConfiguredAddressesGetIt() {
        ReflectionTestUtils.setField(controller, "incidentNotifyEmails", List.of(" ops@bcube.test ", "", "boss@bcube.test"));

        controller.incidentReported(request());

        verify(mailService).sendIncidentReportedEmails(eq(List.of("ops@bcube.test", "boss@bcube.test")), any());
        verifyNoInteractions(userRepository);
    }

    @Test
    void withoutConfigurationEveryAdminGetsIt() {
        ReflectionTestUtils.setField(controller, "incidentNotifyEmails", List.of());
        User admin = new User();
        admin.setEmail("admin@bcube.test");
        when(userRepository.findAllByRole(Role.ADMIN)).thenReturn(List.of(admin));

        controller.incidentReported(request());

        verify(mailService).sendIncidentReportedEmails(eq(List.of("admin@bcube.test")), any());
    }
}

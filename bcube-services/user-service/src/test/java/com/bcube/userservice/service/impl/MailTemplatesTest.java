package com.bcube.userservice.service.impl;

import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.dto.request.IncidentNotificationRequest;
import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import org.junit.jupiter.params.ParameterizedTest;
import org.junit.jupiter.params.provider.ValueSource;
import org.mockito.ArgumentCaptor;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.test.util.ReflectionTestUtils;
import org.thymeleaf.spring6.SpringTemplateEngine;
import org.thymeleaf.templateresolver.ClassLoaderTemplateResolver;

import java.nio.file.Files;
import java.nio.file.Path;
import java.util.List;
import java.util.Optional;
import java.util.Properties;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.atLeastOnce;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/**
 * Every mail renders in both languages with the shared layout, and carries a plain-text part.
 * With -Dbcube.mail.preview=<dir> the HTML is also written there, to look at it in a browser.
 */
class MailTemplatesTest {

    @ParameterizedTest
    @ValueSource(strings = {"de", "en"})
    void everyMailRendersWithTheLayout(String language) throws Exception {
        JavaMailSender sender = mock(JavaMailSender.class);
        UserRepository users = mock(UserRepository.class);
        when(sender.createMimeMessage()).thenAnswer(invocation -> new MimeMessage(Session.getInstance(new Properties())));
        when(users.findByEmailIgnoreCase("anna@example.com"))
                .thenReturn(Optional.of(User.builder().email("anna@example.com").language(language).build()));

        ClassLoaderTemplateResolver resolver = new ClassLoaderTemplateResolver();
        resolver.setPrefix("templates/");
        resolver.setSuffix(".html");
        resolver.setCharacterEncoding("UTF-8");
        SpringTemplateEngine engine = new SpringTemplateEngine();
        engine.setTemplateResolver(resolver);
        MailService mail = new MailService(sender, engine, users);
        ReflectionTestUtils.setField(mail, "frontendUrl", "https://bcube.at");
        ReflectionTestUtils.setField(mail, "fromAddress", "noreply@example.com");
        ReflectionTestUtils.setField(mail, "fromName", "bcube");

        String to = "anna@example.com";
        String date = "05. März 2027";
        String time = "18:00–21:00 Uhr";
        // The user-triggered mails take the request's language; outside a request the stored one.
        mail.sendWelcomeEmail(to, "Anna");
        mail.sendEmailVerificationCode(to, "Anna", "482913");
        mail.sendPasswordResetCode(to, "Anna", "730215");
        mail.sendPasswordChangedConfirmation(to, "Anna");
        mail.sendAccountDeletedEmail(to, "Anna", language);
        mail.sendBookingConfirmedEmail(to, "Anna", "Cube Neubau", date, time);
        mail.sendBookingReminderEmail(to, "Anna", "Cube Neubau", date, time);
        mail.sendBookingCancelledEmail(to, "Anna", "Cube Neubau", date, time, "Eine bereits erfolgte Zahlung wird automatisch rückerstattet.");
        mail.sendPaymentSucceededEmail(to, "Anna", "Cube Neubau", date, "€ 36,00");
        mail.sendPaymentFailedEmail(to, "Anna", "Cube Neubau", date);
        mail.sendRefundProcessedEmail(to, "Anna", "Cube Neubau", "€ 36,00");
        IncidentNotificationRequest incident = new IncidentNotificationRequest();
        incident.setIncidentId(7L);
        incident.setStudioName("Cube Neubau");
        incident.setCustomerName("Max Muster");
        incident.setCustomerEmail("max@example.com");
        incident.setDate(date);
        incident.setTime(time);
        incident.setPhase("beim Einchecken");
        incident.setDescription("Das Kabel am Keyboard wackelt.");
        incident.setImageCount(2);
        mail.sendIncidentReportedEmails(List.of(to), incident);
        for (com.bcube.userservice.alerts.OpsAlertKind kind : com.bcube.userservice.alerts.OpsAlertKind.values()) {
            com.bcube.userservice.service.dto.request.OpsAlertRequest alert = new com.bcube.userservice.service.dto.request.OpsAlertRequest();
            alert.setKind(kind);
            alert.setBookingId(42L);
            alert.setStudioName("Cube Neubau");
            alert.setWhen("05.03.2027, 18:00");
            alert.setDetail("Connection refused");
            mail.sendOpsAlertEmails(List.of(to), alert);
        }

        ArgumentCaptor<MimeMessage> sent = ArgumentCaptor.forClass(MimeMessage.class);
        verify(sender, atLeastOnce()).send(sent.capture());
        assertThat(sent.getAllValues()).hasSize(12 + com.bcube.userservice.alerts.OpsAlertKind.values().length);

        String preview = System.getProperty("bcube.mail.preview");
        int i = 0;
        for (MimeMessage message : sent.getAllValues()) {
            String html = MailServiceLanguageTest.html(message);
            String text = MailServiceLanguageTest.text(message);
            assertThat(html).contains("bcube-logo-white.png", "https://bcube.at").doesNotContain("th:text", "th:replace", "th:if", ">null<", "None");
            assertThat(text).isNotBlank().doesNotContain("<", "display:none");
            assertThat(message.getFrom()[0].toString()).isEqualTo("bcube <noreply@example.com>");
            if ("en".equals(language)) {
                assertThat(html).contains("your time to create").doesNotContain("Hallo", "Buchung");
            } else {
                assertThat(html).contains("kreativ zu sein");
            }
            if (preview != null) {
                Path dir = Files.createDirectories(Path.of(preview, language));
                Files.writeString(dir.resolve(String.format("%02d.html", ++i)), html);
                Files.writeString(dir.resolve(String.format("%02d.txt", i)), message.getSubject() + "\n\n" + text);
            }
        }
    }
}

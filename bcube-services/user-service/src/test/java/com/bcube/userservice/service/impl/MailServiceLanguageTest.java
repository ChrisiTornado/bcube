package com.bcube.userservice.service.impl;

import com.bcube.userservice.i18n.EmailText;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import jakarta.mail.Session;
import jakarta.mail.internet.MimeMessage;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.mockito.ArgumentCaptor;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.test.util.ReflectionTestUtils;
import org.thymeleaf.spring6.SpringTemplateEngine;
import org.thymeleaf.templateresolver.ClassLoaderTemplateResolver;

import java.util.Optional;
import java.util.Properties;

import static org.assertj.core.api.Assertions.assertThat;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

/** Emails go out in the recipient's stored language, with the real templates. */
class MailServiceLanguageTest {

    private final JavaMailSender mailSender = mock(JavaMailSender.class);
    private final UserRepository userRepository = mock(UserRepository.class);
    private MailService mailService;

    @BeforeEach
    void setUp() {
        ClassLoaderTemplateResolver resolver = new ClassLoaderTemplateResolver();
        resolver.setPrefix("templates/");
        resolver.setSuffix(".html");
        resolver.setCharacterEncoding("UTF-8");
        SpringTemplateEngine engine = new SpringTemplateEngine();
        engine.setTemplateResolver(resolver);
        mailService = new MailService(mailSender, engine, userRepository);
        ReflectionTestUtils.setField(mailService, "frontendUrl", "http://localhost");
        when(mailSender.createMimeMessage()).thenAnswer(invocation -> new MimeMessage(Session.getInstance(new Properties())));
    }

    /** The HTML part of a sent mail (the message is multipart: text + HTML). */
    static String html(MimeMessage message) throws Exception {
        return part(parsed(message).getContent(), "text/html");
    }

    static String text(MimeMessage message) throws Exception {
        return part(parsed(message).getContent(), "text/plain");
    }

    /** As the recipient gets it: written out and read back (sets the parts' content types). */
    private static MimeMessage parsed(MimeMessage message) throws Exception {
        java.io.ByteArrayOutputStream out = new java.io.ByteArrayOutputStream();
        message.writeTo(out);
        return new MimeMessage(Session.getInstance(new Properties()), new java.io.ByteArrayInputStream(out.toByteArray()));
    }

    private static String part(Object content, String type) throws Exception {
        if (content instanceof jakarta.mail.Multipart multipart) {
            for (int i = 0; i < multipart.getCount(); i++) {
                jakarta.mail.BodyPart body = multipart.getBodyPart(i);
                String found = body.isMimeType(type) ? (String) body.getContent() : part(body.getContent(), type);
                if (found != null) return found;
            }
        }
        return null;
    }

    private MimeMessage sentMessage() {
        ArgumentCaptor<MimeMessage> captor = ArgumentCaptor.forClass(MimeMessage.class);
        verify(mailSender).send(captor.capture());
        return captor.getValue();
    }

    private void userWithLanguage(String email, String language) {
        when(userRepository.findByEmailIgnoreCase(email)).thenReturn(Optional.of(User.builder().email(email).language(language).build()));
    }

    @Test
    void englishUserGetsTheEnglishMail() throws Exception {
        userWithLanguage("anna@example.com", "en");
        mailService.sendBookingCancelledEmail("anna@example.com", "Anna", "Cube 1", "05. März 2027", "12:00–15:00 Uhr",
                "Eine bereits erfolgte Zahlung wird automatisch rückerstattet.");

        MimeMessage message = sentMessage();
        String html = html(message);
        assertThat(message.getSubject()).isEqualTo("Cancelled: Cube 1, 05 March 2027");
        assertThat(html).contains("Your booking has been cancelled", "05 March 2027", "12:00–15:00", "Any payment already made is refunded automatically.")
                .doesNotContain("Uhr", "storniert");
    }

    @Test
    void germanUserGetsTheGermanMail() throws Exception {
        userWithLanguage("ben@example.com", "de");
        mailService.sendBookingConfirmedEmail("ben@example.com", "Ben", "Cube 1", "05. März 2027", "12:00–15:00 Uhr");

        MimeMessage message = sentMessage();
        assertThat(message.getSubject()).isEqualTo("🎸 Gebucht: Cube 1, 05. März 2027");
        assertThat(html(message)).contains("Deine Session steht", "05. März 2027", "12:00–15:00 Uhr");
        assertThat(text(message)).contains("Hallo Ben,", "Cube 1", "Buchung ansehen: http://localhost/bookings");
    }

    @Test
    void unknownAddressGetsGerman() throws Exception {
        when(userRepository.findByEmailIgnoreCase("ops@example.com")).thenReturn(Optional.empty());
        mailService.sendPaymentFailedEmail("ops@example.com", "Ops", "Cube 1", "05. März 2027");
        assertThat(sentMessage().getSubject()).isEqualTo("Zahlung fehlgeschlagen: Cube 1, 05. März 2027");
    }

    @Test
    void germanFiguresAreRewrittenForEnglish() {
        assertThat(EmailText.date("05. Jänner 2027")).isEqualTo("05 January 2027");
        assertThat(EmailText.date("05. Dezember, 2026")).isEqualTo("05 December 2026");
        assertThat(EmailText.time("09:00–10:30 Uhr")).isEqualTo("09:00–10:30");
        assertThat(EmailText.amount("€ 1.234,50")).isEqualTo("€1,234.50");
        assertThat(EmailText.amount("€ 15,00")).isEqualTo("€15.00");
    }
}

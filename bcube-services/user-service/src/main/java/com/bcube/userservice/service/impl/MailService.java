package com.bcube.userservice.service.impl;

import jakarta.mail.MessagingException;
import jakarta.mail.internet.MimeMessage;
import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.mail.javamail.JavaMailSender;
import org.springframework.mail.javamail.MimeMessageHelper;
import org.springframework.stereotype.Service;
import org.thymeleaf.TemplateEngine;
import org.thymeleaf.context.Context;

import com.bcube.security.i18n.Messages;
import com.bcube.userservice.i18n.EmailText;
import com.bcube.userservice.i18n.RequestLanguage;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import java.util.Locale;
import java.util.HashMap;
import java.util.List;
import com.bcube.userservice.service.dto.request.IncidentNotificationRequest;
import java.util.Map;

/**
 * Every method here sends a branded HTML email (Thymeleaf templates under
 * resources/templates/email/). Methods backing a flow the user is actively waiting on
 * (password-reset code) let send failures propagate, since a silently-swallowed failure would
 * leave the user stuck with no way to know the code never arrived. Methods that are best-effort
 * side effects of something else (welcome, deletion, booking, payment notifications) catch and
 * log instead, so a mail outage never blocks the primary operation.
 */
@Slf4j
@Service
@RequiredArgsConstructor
public class MailService {
    private final JavaMailSender mailSender;
    private final TemplateEngine templateEngine;
    private final UserRepository userRepository;

    @Value("${frontend.url}")
    private String frontendUrl;

    public void sendPasswordResetCode(String to, String firstName, String code) {
        String lang = ownRequestLanguage(to);
        sendHtmlEmail(to, subject(lang, "Dein Passwort-Zurücksetzen-Code", "Your password reset code"), template(lang, "password-reset"), Map.of(
                "firstName", firstName,
                "code", code
        ));
    }

    public void sendEmailVerificationCode(String to, String firstName, String code) {
        String lang = ownRequestLanguage(to);
        sendHtmlEmailSafely(to, subject(lang, "Bestätige deine E-Mail-Adresse", "Confirm your email address"), template(lang, "email-verify"), Map.of(
                "firstName", firstName == null ? "" : firstName,
                "code", code
        ));
    }

    public void sendPasswordChangedConfirmation(String to, String firstName) {
        String lang = ownRequestLanguage(to);
        sendHtmlEmailSafely(to, subject(lang, "Dein Passwort wurde geändert", "Your password has been changed"), template(lang, "password-changed"), Map.of(
                "firstName", firstName
        ));
    }

    public void sendWelcomeEmail(String to, String firstName) {
        String lang = ownRequestLanguage(to);
        sendHtmlEmailSafely(to, subject(lang, "Willkommen bei bcube!", "Welcome to bcube!"), template(lang, "welcome"), Map.of(
                "firstName", firstName,
                "appUrl", frontendUrl + "/studios"
        ));
    }

    /** The account is gone by now, so the language comes with the call. */
    public void sendAccountDeletedEmail(String to, String firstName, String language) {
        String lang = Messages.language(language);
        sendHtmlEmailSafely(to, subject(lang, "Dein bcube-Account wurde gelöscht", "Your bcube account has been deleted"), template(lang, "account-deleted"), Map.of(
                "firstName", firstName
        ));
    }

    public void sendBookingConfirmedEmail(String to, String firstName, String studioName, String date, String time) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Deine Buchung ist bestätigt", "Your booking is confirmed"), template(lang, "booking-confirmed"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "time", time(lang, time),
                "appUrl", frontendUrl + "/bookings"
        ));
    }

    public void sendBookingCancelledEmail(String to, String firstName, String studioName, String date, String time, String refundNote) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Deine Buchung wurde storniert", "Your booking has been cancelled"), template(lang, "booking-cancelled"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "time", time(lang, time),
                "refundNote", refundNote == null ? "" : Messages.translate(refundNote, lang),
                "appUrl", frontendUrl + "/studios"
        ));
    }

    public void sendBookingReminderEmail(String to, String firstName, String studioName, String date, String time) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Dein Termin steht bald an", "Your session is coming up soon"), template(lang, "booking-reminder"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "time", time(lang, time),
                "appUrl", frontendUrl + "/bookings"
        ));
    }

    /** One mail per recipient, so the admins do not see each other's addresses. */
    public void sendIncidentReportedEmails(List<String> recipients, IncidentNotificationRequest incident) {
        for (String recipient : recipients) {
            String lang = languageOf(recipient);
            Map<String, Object> variables = new HashMap<>();
            variables.put("studioName", incident.getStudioName());
            variables.put("customerName", incident.getCustomerName());
            variables.put("customerEmail", incident.getCustomerEmail() == null ? "" : incident.getCustomerEmail());
            variables.put("date", date(lang, incident.getDate()));
            variables.put("time", time(lang, incident.getTime()));
            variables.put("phase", isEnglish(lang) ? englishPhase(incident.getPhase()) : incident.getPhase());
            variables.put("description", incident.getDescription());
            variables.put("imageCount", incident.getImageCount());
            variables.put("appUrl", frontendUrl + "/admin-dashboard/incidents/" + incident.getIncidentId());
            String subject = subject(lang, "Neue Meldung: ", "New report: ") + incident.getStudioName();
            sendHtmlEmailSafely(recipient, subject, template(lang, "incident-reported"), variables);
        }
    }

    public void sendPaymentSucceededEmail(String to, String firstName, String studioName, String date, String amount) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Dein Zahlungsbeleg", "Your payment receipt"), template(lang, "payment-succeeded"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "amount", amount(lang, amount)
        ));
    }

    public void sendPaymentFailedEmail(String to, String firstName, String studioName, String date) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Deine Zahlung konnte nicht verarbeitet werden", "Your payment couldn't be processed"), template(lang, "payment-failed"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "appUrl", frontendUrl + "/studios"
        ));
    }

    public void sendRefundProcessedEmail(String to, String firstName, String studioName, String amount) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Deine Rückerstattung wurde veranlasst", "Your refund is on its way"), template(lang, "refund-processed"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "amount", amount(lang, amount)
        ));
    }

    /** The recipient's stored language; German for an address without an account. */
    String languageOf(String email) {
        if (email == null) return Messages.GERMAN;
        return userRepository.findByEmailIgnoreCase(email).map(User::getLanguage).map(Messages::language).orElse(Messages.GERMAN);
    }

    /** For mails the user triggers themselves (sign-up, password): the language they're using right now. */
    private String ownRequestLanguage(String email) {
        return RequestLanguage.current().orElseGet(() -> languageOf(email));
    }

    private static boolean isEnglish(String lang) {
        return Messages.ENGLISH.equals(lang);
    }

    private static String subject(String lang, String german, String english) {
        return isEnglish(lang) ? english : german;
    }

    private static String template(String lang, String name) {
        return isEnglish(lang) ? "email/en/" + name : "email/" + name;
    }

    private static String date(String lang, String value) {
        return isEnglish(lang) ? EmailText.date(value) : value;
    }

    private static String time(String lang, String value) {
        return isEnglish(lang) ? EmailText.time(value) : value;
    }

    private static String amount(String lang, String value) {
        return isEnglish(lang) ? EmailText.amount(value) : value;
    }

    private static String englishPhase(String phase) {
        if (phase == null) return null;
        return phase.contains("Auschecken") ? "at check-out" : phase.contains("Einchecken") ? "at check-in" : phase;
    }

    private void sendHtmlEmailSafely(String to, String subject, String template, Map<String, Object> variables) {
        try {
            sendHtmlEmail(to, subject, template, variables);
        } catch (Exception e) {
            log.error("E-Mail '{}' an {} konnte nicht gesendet werden: {}", template, to, e.getMessage(), e);
        }
    }

    private void sendHtmlEmail(String to, String subject, String template, Map<String, Object> variables) {
        Context context = new Context(template.startsWith("email/en/") ? Locale.ENGLISH : Locale.GERMAN);
        context.setVariables(variables);
        String html = templateEngine.process(template, context);

        try {
            MimeMessage message = mailSender.createMimeMessage();
            MimeMessageHelper helper = new MimeMessageHelper(message, "UTF-8");
            helper.setTo(to);
            helper.setSubject(subject);
            helper.setText(html, true);
            mailSender.send(message);
        } catch (MessagingException e) {
            throw new RuntimeException("E-Mail konnte nicht erstellt werden", e);
        }
    }
}

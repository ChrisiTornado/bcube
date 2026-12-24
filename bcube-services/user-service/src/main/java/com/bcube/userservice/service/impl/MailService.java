package com.bcube.userservice.service.impl;

import com.bcube.userservice.alerts.OpsAlertTexts;
import com.bcube.userservice.service.dto.request.OpsAlertRequest;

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

    /** The sending address (the SMTP login); shown as "bcube <address>". Empty: the server's default. */
    @Value("${spring.mail.username:}")
    private String fromAddress;

    @Value("${bcube.mail.from-name:bcube}")
    private String fromName;

    public void sendPasswordResetCode(String to, String firstName, String code) {
        String lang = ownRequestLanguage(to);
        sendHtmlEmail(to, subject(lang, "Passwort zurücksetzen: dein Code", "Reset your password: your code"), template(lang, "password-reset"), Map.of(
                "firstName", firstName,
                "code", code
        ));
    }

    public void sendEmailVerificationCode(String to, String firstName, String code) {
        String lang = ownRequestLanguage(to);
        sendHtmlEmailSafely(to, subject(lang, "Dein bcube-Code: " + code, "Your bcube code: " + code), template(lang, "email-verify"), Map.of(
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
        sendHtmlEmailSafely(to, subject(lang, "Willkommen bei bcube 🎶", "Welcome to bcube 🎶"), template(lang, "welcome"), Map.of(
                "firstName", firstName == null ? "" : firstName,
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
        String where = studioName + ", " + date(lang, date);
        sendHtmlEmailSafely(to, subject(lang, "🎸 Gebucht: " + where, "🎸 Booked: " + where), template(lang, "booking-confirmed"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "time", time(lang, time),
                "appUrl", frontendUrl + "/bookings"
        ));
    }

    public void sendBookingCancelledEmail(String to, String firstName, String studioName, String date, String time, String refundNote) {
        String lang = languageOf(to);
        String where = studioName + ", " + date(lang, date);
        sendHtmlEmailSafely(to, subject(lang, "Storniert: " + where, "Cancelled: " + where), template(lang, "booking-cancelled"), Map.of(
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
        String where = studioName + ", " + date(lang, date);
        // Not "safely": a failure reaches booking-service, which tries again.
        sendHtmlEmail(to, subject(lang, "⏰ Bald geht's los: " + where, "⏰ Coming up: " + where), template(lang, "booking-reminder"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "time", time(lang, time),
                "appUrl", frontendUrl + "/bookings",
                "showManage", true
        ));
    }

    /** The door code, shortly before the start. Throws when it cannot be sent (booking-service retries). */
    public void sendBookingCodeEmail(String to, String firstName, String studioName, String date, String time,
                                     String code, String codeValidFrom) {
        String lang = languageOf(to);
        String where = studioName + ", " + date(lang, date);
        sendHtmlEmail(to, subject(lang, "🔑 Dein Türcode: " + where, "🔑 Your door code: " + where), template(lang, "booking-code"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "time", time(lang, time),
                "code", code,
                "codeValidFrom", codeValidFrom,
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

    /** A problem that needs a person, to the team; each recipient in their account's language. */
    public void sendOpsAlertEmails(List<String> recipients, OpsAlertRequest alert) {
        for (String recipient : recipients) {
            String lang = languageOf(recipient);
            OpsAlertTexts texts = OpsAlertTexts.of(alert.getKind(), isEnglish(lang));
            Map<String, Object> variables = new HashMap<>();
            variables.put("title", texts.title());
            variables.put("text", texts.text());
            variables.put("todo", texts.todo());
            variables.put("badge", texts.badge());
            variables.put("emoji", texts.emoji());
            variables.put("bookingId", alert.getBookingId() == null ? "" : "#" + alert.getBookingId());
            variables.put("studioName", alert.getStudioName() == null ? "" : alert.getStudioName());
            variables.put("when", alert.getWhen() == null ? "" : alert.getWhen());
            variables.put("detail", alert.getDetail() == null ? "" : alert.getDetail());
            variables.put("appUrl", frontendUrl + "/admin-dashboard");
            String where = alert.getStudioName() == null ? "" : ", " + alert.getStudioName();
            sendHtmlEmailSafely(recipient, "⚠️ " + texts.subject() + where, template(lang, "ops-alert"), variables);
        }
    }

    /** A file attached to a mail. */
    public record Attachment(String filename, byte[] content, String contentType) {
    }

    /** The receipt; [invoice], when there is one, is attached as PDF. */
    public void sendPaymentSucceededEmail(String to, String firstName, String studioName, String date, String amount, Attachment invoice) {
        String lang = languageOf(to);
        Map<String, Object> variables = new HashMap<>();
        variables.put("firstName", firstName);
        variables.put("studioName", studioName);
        variables.put("date", date(lang, date));
        variables.put("amount", amount(lang, amount));
        variables.put("invoiceAttached", invoice != null);
        String subject = subject(lang, "Zahlungsbeleg: " + amount(lang, amount) + " für " + studioName,
                "Receipt: " + amount(lang, amount) + " for " + studioName);
        try {
            sendHtmlEmail(to, subject, template(lang, "payment-succeeded"), variables, invoice == null ? List.of() : List.of(invoice));
        } catch (Exception e) {
            log.error("E-Mail 'payment-succeeded' an {} konnte nicht gesendet werden: {}", to, e.getMessage(), e);
        }
    }

    /** The invoice, after the visit (or a storno that keeps money); attached as PDF. */
    public void sendInvoiceEmail(String to, String firstName, String studioName, String date, String amount, Attachment invoice) {
        String lang = languageOf(to);
        Map<String, Object> variables = new HashMap<>();
        variables.put("firstName", firstName);
        variables.put("studioName", studioName);
        variables.put("date", date(lang, date));
        variables.put("amount", amount(lang, amount));
        variables.put("invoiceAttached", invoice != null);
        String subject = subject(lang, "Deine Rechnung für " + studioName, "Your invoice for " + studioName);
        try {
            sendHtmlEmail(to, subject, template(lang, "invoice"), variables, invoice == null ? List.of() : List.of(invoice));
        } catch (Exception e) {
            log.error("E-Mail 'invoice' an {} konnte nicht gesendet werden: {}", to, e.getMessage(), e);
        }
    }

    public void sendPaymentFailedEmail(String to, String firstName, String studioName, String date) {
        String lang = languageOf(to);
        String where = studioName + ", " + date(lang, date);
        sendHtmlEmailSafely(to, subject(lang, "Zahlung fehlgeschlagen: " + where, "Payment failed: " + where), template(lang, "payment-failed"), Map.of(
                "firstName", firstName,
                "studioName", studioName,
                "date", date(lang, date),
                "appUrl", frontendUrl + "/studios"
        ));
    }

    public void sendRefundProcessedEmail(String to, String firstName, String studioName, String amount) {
        String lang = languageOf(to);
        sendHtmlEmailSafely(to, subject(lang, "Rückerstattung veranlasst: " + amount(lang, amount), "Refund issued: " + amount(lang, amount)), template(lang, "refund-processed"), Map.of(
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
        sendHtmlEmail(to, subject, template, variables, List.of());
    }

    static final String LOGO_CID = "bcube-logo";

    private void sendHtmlEmail(String to, String subject, String template, Map<String, Object> variables, List<Attachment> attachments) {
        Context context = new Context(template.startsWith("email/en/") ? Locale.ENGLISH : Locale.GERMAN);
        context.setVariables(variables);
        context.setVariable("frontendUrl", frontendUrl);
        String html = templateEngine.process(template, context);

        try {
            MimeMessage message = mailSender.createMimeMessage();
            // Multipart: a plain-text version next to the HTML (spam filters and text-only clients).
            MimeMessageHelper helper = new MimeMessageHelper(message, true, "UTF-8");
            if (fromAddress != null && !fromAddress.isBlank()) {
                helper.setFrom(fromAddress, fromName);
            }
            helper.setTo(to);
            helper.setSubject(subject);
            helper.setText(EmailText.plain(html), html);
            // The logo travels inside the mail (cid:), so it shows without loading anything from
            // the web (and locally, where the frontend is only on localhost).
            if (html.contains("cid:" + LOGO_CID)) {
                helper.addInline(LOGO_CID, new org.springframework.core.io.ClassPathResource("mail/bcube-logo-white.png"), "image/png");
            }
            for (Attachment attachment : attachments) {
                helper.addAttachment(attachment.filename(), new org.springframework.core.io.ByteArrayResource(attachment.content()), attachment.contentType());
            }
            mailSender.send(message);
        } catch (MessagingException | java.io.UnsupportedEncodingException e) {
            throw new RuntimeException("E-Mail konnte nicht erstellt werden", e);
        }
    }
}

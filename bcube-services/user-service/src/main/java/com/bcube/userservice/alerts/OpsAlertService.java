package com.bcube.userservice.alerts;

import com.bcube.userservice.persistance.entity.Role;
import com.bcube.userservice.persistance.entity.User;
import com.bcube.userservice.persistance.repository.UserRepository;
import com.bcube.userservice.service.dto.request.OpsAlertRequest;
import com.bcube.userservice.service.impl.MailService;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;
import java.util.List;
import java.util.Map;
import java.util.Objects;
import java.util.concurrent.ConcurrentHashMap;

/**
 * Mails the team about problems that need a person. The same alert (kind + booking/cube) goes out
 * at most once every {@link #REPEAT_AFTER}, so a retry loop in another service cannot flood the inbox.
 * Recipients: bcube.alerts.notify-emails, else bcube.incidents.notify-emails, else every admin.
 */
@Slf4j
@Service
public class OpsAlertService {
    static final Duration REPEAT_AFTER = Duration.ofHours(6);

    private final MailService mailService;
    private final UserRepository userRepository;
    private final List<String> alertEmails;
    private final List<String> incidentEmails;
    private final Map<String, Instant> lastSent = new ConcurrentHashMap<>();

    public OpsAlertService(MailService mailService, UserRepository userRepository,
                           @Value("${bcube.alerts.notify-emails:}") List<String> alertEmails,
                           @Value("${bcube.incidents.notify-emails:}") List<String> incidentEmails) {
        this.mailService = mailService;
        this.userRepository = userRepository;
        this.alertEmails = alertEmails;
        this.incidentEmails = incidentEmails;
    }

    /** @return whether a mail went out (false: the same alert was sent recently). */
    public boolean raise(OpsAlertRequest alert) {
        return raise(alert, Instant.now());
    }

    boolean raise(OpsAlertRequest alert, Instant now) {
        String key = alert.getKind() + "|" + Objects.toString(alert.getBookingId(), "") + "|" + Objects.toString(alert.getStudioName(), "");
        Instant previous = lastSent.get(key);
        if (previous != null && previous.plus(REPEAT_AFTER).isAfter(now)) {
            log.info("Ops-Alert {} schon um {} gesendet, nicht erneut", key, previous);
            return false;
        }
        lastSent.put(key, now);
        List<String> recipients = recipients();
        log.warn("Ops-Alert {} an {} Empfänger: {}", key, recipients.size(), alert.getDetail());
        mailService.sendOpsAlertEmails(recipients, alert);
        return true;
    }

    private List<String> recipients() {
        for (List<String> configured : List.of(alertEmails, incidentEmails)) {
            List<String> emails = configured.stream().map(String::trim).filter(email -> !email.isEmpty()).toList();
            if (!emails.isEmpty()) return emails;
        }
        return userRepository.findAllByRole(Role.ADMIN).stream().map(User::getEmail).toList();
    }
}

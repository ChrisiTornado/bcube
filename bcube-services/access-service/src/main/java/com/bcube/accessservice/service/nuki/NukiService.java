package com.bcube.accessservice.service.nuki;

import org.springframework.core.ParameterizedTypeReference;
import org.springframework.web.client.HttpClientErrorException;

import lombok.RequiredArgsConstructor;
import lombok.extern.slf4j.Slf4j;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.stereotype.Service;
import org.springframework.web.client.RestClient;

import java.time.Instant;
import java.time.ZoneOffset;
import java.time.format.DateTimeFormatter;
import java.util.List;
import java.util.Map;

@Slf4j
@Service
@RequiredArgsConstructor
public class NukiService {
    private final RestClient nukiRestClient;
    private static final DateTimeFormatter NUKI_FORMATTER =
            DateTimeFormatter.ofPattern("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'").withZone(ZoneOffset.UTC);

    // TEMPORARY until launch: Nuki is intentionally kept deactivated during payment-flow
    // testing (avoids real per-use Nuki costs). Flip nuki.mock-enabled back to false (or
    // remove the property) before going live - defaults to false so this is opt-in only.
    @Value("${nuki.mock-enabled:false}")
    private boolean mockEnabled;

    /**
     * Removes one keypad code from the lock: Nuki gives no id when a code is added, so it is found
     * by its name (unique per code, see {@link #codeName}). No such code (already removed) counts
     * as done.
     */
    public void removeSmartKeyCode(Long bookingId, Long permissionId, Long smartlockId) {
        if (mockEnabled) {
            log.info("nuki.mock-enabled=true - skipping Nuki removal for booking {} (smartlock {})", bookingId, smartlockId);
            return;
        }
        List<Map<String, Object>> auths;
        try {
            auths = nukiRestClient.get()
                    .uri("smartlock/{smartlockId}/auth", smartlockId)
                    .retrieve()
                    .body(new ParameterizedTypeReference<List<Map<String, Object>>>() {});
        } catch (HttpClientErrorException.NotFound e) {
            return; // the lock is gone (or not in this account): no code left to remove
        }
        if (auths == null) {
            return;
        }
        String name = codeName(bookingId, permissionId);
        String legacyName = "Booking " + bookingId; // codes added before names were unique per code
        for (Map<String, Object> auth : auths) {
            Object authName = auth.get("name");
            if ((name.equals(authName) || legacyName.equals(authName)) && auth.get("id") != null) {
                try {
                    nukiRestClient.delete()
                            .uri("smartlock/{smartlockId}/auth/{id}", smartlockId, auth.get("id"))
                            .retrieve()
                            .toBodilessEntity();
                } catch (HttpClientErrorException.NotFound e) {
                    // removed in the meantime
                }
            }
        }
    }

    /** Nuki Web API lock action "unlatch": opens the door like the Nuki app's "Öffnen". */
    static final int ACTION_UNLATCH = 3;

    /**
     * Opens the door remotely (an admin letting someone in when the code does not work). Nuki sends
     * the command through the bridge; the lock needs a connection for this, unlike the keypad codes.
     */
    public void openLock(Long smartlockId) {
        if (mockEnabled) {
            log.info("nuki.mock-enabled=true - skipping remote opening of smartlock {}", smartlockId);
            return;
        }
        nukiRestClient.post()
                .uri("smartlock/{smartlockId}/action", smartlockId)
                .body(Map.of("action", ACTION_UNLATCH))
                .retrieve()
                .toBodilessEntity();
    }

    /** Whether Nuki is switched off (nuki.mock-enabled): no lock is called. */
    public boolean isMock() {
        return mockEnabled;
    }

    /** Every lock of the Nuki account with its state ({@code GET /smartlock}); empty in mock mode. */
    public List<Map<String, Object>> listSmartlocks() {
        if (mockEnabled) {
            return List.of();
        }
        List<Map<String, Object>> locks = nukiRestClient.get()
                .uri("smartlock")
                .retrieve()
                .body(new ParameterizedTypeReference<List<Map<String, Object>>>() {});
        return locks == null ? List.of() : locks;
    }

    /**
     * One name per code, not per booking: a booking can get a new code on the same lock while the
     * removal of its old one is still pending, and that removal must not hit the new one.
     */
    static String codeName(Long bookingId, Long permissionId) {
        return "Booking " + bookingId + "/" + permissionId;
    }

    public void addSmartKeyCode(Long bookingId, Long permissionId, int pinCode, Long smartlockId, Instant validfrom, Instant validuntil) {
        if (mockEnabled) {
            log.info("nuki.mock-enabled=true - skipping real Nuki call for booking {} (smartlock {})", bookingId, smartlockId);
            return;
        }

        nukiRestClient.put()
                .uri("smartlock/auth")
                .body(Map.of(
                        "name", codeName(bookingId, permissionId),
                        "type", 13,
                        "code", pinCode,
                        "smartlockIds", List.of(String.valueOf(smartlockId)),
                        "allowedFromDate", NUKI_FORMATTER.format(validfrom),
                        "allowedUntilDate", NUKI_FORMATTER.format(validuntil),
                        "allowedWeekDays", 127
                ))
                .retrieve()
                .toBodilessEntity();
    }
}

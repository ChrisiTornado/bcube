package com.bcube.security;

import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.http.MediaType;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientException;

/** Sends audit events to user-service's {@code /internal/audit} with the internal key. */
public class HttpAuditSink implements AuditSink {

    private static final Logger log = LoggerFactory.getLogger(HttpAuditSink.class);

    private final RestClient client;
    private final String url;
    private final String internalKey;

    public HttpAuditSink(RestClient client, String url, String internalKey) {
        this.client = client;
        this.url = url;
        this.internalKey = internalKey;
    }

    @Override
    public void store(AuditEvent event) {
        try {
            client.post().uri(url)
                    .header(InternalKeyFilter.HEADER, internalKey)
                    .contentType(MediaType.APPLICATION_JSON)
                    .body(event)
                    .retrieve()
                    .toBodilessEntity();
        } catch (RestClientException e) {
            // The action itself is done; losing its log line must not undo or fail it.
            log.warn("Audit-Eintrag nicht gespeichert ({} {} {}): {}", event.action(), event.targetType(), event.targetId(), e.getMessage());
        }
    }
}

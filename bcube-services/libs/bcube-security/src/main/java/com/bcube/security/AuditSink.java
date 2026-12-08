package com.bcube.security;

/** Where audit events go: user-service stores them itself, every other service sends them there. */
public interface AuditSink {
    void store(AuditEvent event);
}

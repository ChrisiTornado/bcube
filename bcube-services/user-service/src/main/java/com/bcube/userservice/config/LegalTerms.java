package com.bcube.userservice.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;
import org.springframework.context.annotation.Configuration;

/**
 * The current version of the terms (AGB + privacy policy), {@code bcube.legal.terms-version}.
 * Raise it whenever the legal texts change materially: every user is then asked to accept again
 * (their stored version no longer matches).
 */
@ConfigurationProperties("bcube.legal")
public record LegalTerms(@DefaultValue("2026-12") String termsVersion) {

    @Configuration
    @EnableConfigurationProperties(LegalTerms.class)
    static class Registration {
    }
}

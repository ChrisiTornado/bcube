package com.bcube.studioservice.config;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;
import org.springframework.context.annotation.Configuration;

/**
 * Studio rules from {@code bcube.studio.rules.*}: studio-service checks them on create/update, the
 * web and the app read them from {@code GET /api/studios/rules} instead of keeping their own copy.
 *
 * @param imageCount how many images a cube has (the first is the preview)
 */
@ConfigurationProperties("bcube.studio.rules")
public record StudioRules(@DefaultValue("5") int imageCount) {

    public static final StudioRules DEFAULTS = new StudioRules(5);

    @Configuration
    @EnableConfigurationProperties(StudioRules.class)
    static class Registration {
    }
}

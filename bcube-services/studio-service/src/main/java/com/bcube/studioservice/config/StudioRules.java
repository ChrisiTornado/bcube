package com.bcube.studioservice.config;

import com.bcube.studioservice.persistance.entity.EquipmentCategory;
import com.fasterxml.jackson.annotation.JsonProperty;
import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.EnableConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;
import org.springframework.context.annotation.Configuration;

import java.util.Arrays;
import java.util.List;

/**
 * Studio rules from {@code bcube.studio.rules.*}: studio-service checks them on create/update, the
 * web and the app read them from {@code GET /api/studios/rules} instead of keeping their own copy.
 *
 * @param imageCount   how many images a cube has (the first is the preview)
 * @param maxEquipment how many pieces of equipment a cube lists at most
 * @param maxCapacity  the highest number of people a cube can be stated for
 * @param maxSizeSqm   the largest size in square metres
 */
@ConfigurationProperties("bcube.studio.rules")
public record StudioRules(@DefaultValue("5") int imageCount,
                          @DefaultValue("60") int maxEquipment,
                          @DefaultValue("30") int maxCapacity,
                          @DefaultValue("500") int maxSizeSqm) {

    public static final StudioRules DEFAULTS = new StudioRules(5, 60, 30, 500);

    /** Longest house rules / access instructions text (the database column size). */
    @JsonProperty("maxTextLength")
    public int maxTextLength() {
        return 2000;
    }

    /** The equipment groups in display order, with their German labels. */
    @JsonProperty("equipmentCategories")
    public List<CategoryOption> equipmentCategories() {
        return Arrays.stream(EquipmentCategory.values()).map(c -> new CategoryOption(c.name(), c.label())).toList();
    }

    public record CategoryOption(String key, String label) {
    }

    @Configuration
    @EnableConfigurationProperties(StudioRules.class)
    static class Registration {
    }
}

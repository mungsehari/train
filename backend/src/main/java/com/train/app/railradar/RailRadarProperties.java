package com.train.app.railradar;

import org.springframework.boot.context.properties.ConfigurationProperties;
import org.springframework.boot.context.properties.bind.DefaultValue;

/**
 * Settings for the RailRadar API. The key is a secret: keep it in backend/config/application.properties
 * (ignored by git) or in the RAILRADAR_API_KEY environment variable. Never commit it.
 */
@ConfigurationProperties(prefix = "railradar")
public record RailRadarProperties(
        @DefaultValue("") String apiKey,
        @DefaultValue("https://api.railradar.in/v1") String baseUrl,
        /** Calls allowed per calendar month. The free sandbox plan allows 100, keep some spare. */
        @DefaultValue("90") int monthlyBudget,
        @DefaultValue("1440") int timetableCacheMinutes,
        @DefaultValue("2") int liveCacheMinutes,
        @DefaultValue("data/railradar-usage.properties") String usageFile) {

    public boolean enabled() {
        return apiKey != null && !apiKey.isBlank();
    }
}

package com.train.app.station;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

/**
 * Imports stations from a GeoJSON file into the database at startup.
 * The file path is a property, so a newer source can be used without changing code.
 */
@Component
@Order(1)
public class StationDataLoader implements CommandLineRunner {

    private static final Logger log = LoggerFactory.getLogger(StationDataLoader.class);

    private final StationRepository stations;
    private final ObjectMapper mapper;
    private final Resource source;

    public StationDataLoader(StationRepository stations, ObjectMapper mapper,
            @Value("${app.stations.source:classpath:data/stations.json}") Resource source) {
        this.stations = stations;
        this.mapper = mapper;
        this.source = source;
    }

    @Override
    public void run(String... args) throws IOException {
        if (stations.count() > 0) {
            return;
        }
        List<Station> parsed = new ArrayList<>();
        try (InputStream in = source.getInputStream()) {
            for (JsonNode feature : mapper.readTree(in).path("features")) {
                toStation(feature).ifPresent(parsed::add);
            }
        }
        stations.saveAll(parsed);
        log.info("Imported {} stations from {}", parsed.size(), source.getDescription());
    }

    private java.util.Optional<Station> toStation(JsonNode feature) {
        JsonNode p = feature.path("properties");
        String code = text(p, "code");
        String name = text(p, "name");
        // The source has placeholder rows like "XX-ABCD". They are not real stations.
        if (code == null || name == null || code.startsWith("XX-")) {
            return java.util.Optional.empty();
        }
        JsonNode coords = feature.path("geometry").path("coordinates");
        Double lng = coords.isArray() && coords.size() == 2 ? coords.get(0).asDouble() : null;
        Double lat = coords.isArray() && coords.size() == 2 ? coords.get(1).asDouble() : null;
        return java.util.Optional.of(new Station(code, titleCase(name), text(p, "state"), text(p, "zone"),
                text(p, "address"), lat, lng));
    }

    private static String text(JsonNode node, String field) {
        JsonNode v = node.path(field);
        return v.isMissingNode() || v.isNull() || v.asText().isBlank() ? null : v.asText().trim();
    }

    /** "PUNE JN" becomes "Pune Jn". */
    static String titleCase(String s) {
        StringBuilder out = new StringBuilder();
        for (String word : s.toLowerCase(Locale.ROOT).split(" ")) {
            if (word.isEmpty()) {
                continue;
            }
            if (out.length() > 0) {
                out.append(' ');
            }
            out.append(Character.toUpperCase(word.charAt(0))).append(word.substring(1));
        }
        return out.toString();
    }
}

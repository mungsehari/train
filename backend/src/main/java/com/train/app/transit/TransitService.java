package com.train.app.transit;

import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import jakarta.annotation.PostConstruct;
import java.io.IOException;
import java.io.InputStream;
import java.util.ArrayList;
import java.util.List;
import java.util.Optional;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Service;

/** Keeps the transit lines in memory. They come from a data file, nothing is hardcoded here. */
@Service
public class TransitService {

    private static final Logger log = LoggerFactory.getLogger(TransitService.class);

    private final ObjectMapper mapper;
    private final Resource source;
    private volatile List<TransitLine> lines = List.of();
    private volatile String note = "";

    public TransitService(ObjectMapper mapper,
            @Value("${app.transit.source:classpath:data/transit.json}") Resource source) {
        this.mapper = mapper;
        this.source = source;
    }

    @PostConstruct
    void load() throws IOException {
        if (!source.exists()) {
            log.warn("Transit file {} not found. No local or metro lines.", source.getDescription());
            return;
        }
        try (InputStream in = source.getInputStream()) {
            JsonNode root = mapper.readTree(in);
            List<TransitLine> loaded = new ArrayList<>();
            for (JsonNode n : root.path("lines")) {
                TransitLine line = mapper.treeToValue(n, TransitLine.class);
                if (line.stops() != null && line.stops().size() >= 2) {
                    loaded.add(line);
                }
            }
            lines = List.copyOf(loaded);
            note = root.path("note").asText("");
        }
        log.info("Loaded {} transit lines", lines.size());
    }

    public List<TransitLine> lines(String mode, String city) {
        return lines.stream()
                .filter(l -> mode == null || l.mode().equalsIgnoreCase(mode))
                .filter(l -> city == null || l.city().equalsIgnoreCase(city))
                .toList();
    }

    public Optional<TransitLine> line(String id) {
        return lines.stream().filter(l -> l.id().equals(id)).findFirst();
    }

    public String note() {
        return note;
    }
}

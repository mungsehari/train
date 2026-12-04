package com.train.app.source;

import com.fasterxml.jackson.core.JsonParser;
import com.fasterxml.jackson.core.JsonToken;
import com.fasterxml.jackson.databind.JsonNode;
import com.fasterxml.jackson.databind.ObjectMapper;
import java.io.IOException;
import java.io.InputStream;
import java.io.UncheckedIOException;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.annotation.Value;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.core.io.Resource;
import org.springframework.stereotype.Component;

/**
 * Reads the DataMeet Indian Railways files (trains.json and schedules.json).
 * Get them with scripts/fetch-data.sh. If a file is missing the app still starts, with no trains.
 *
 * What this data does NOT have: platform numbers and run days. Those stay unknown (null).
 */
@Component
@ConditionalOnProperty(name = "app.timetable.source", havingValue = "datameet", matchIfMissing = true)
public class DatameetTimetableSource implements TimetableSource {

    private static final Logger log = LoggerFactory.getLogger(DatameetTimetableSource.class);

    /** Short codes used in the source, mapped to readable names. Unknown codes are shown in upper case. */
    private static final Map<String, String> TYPE_NAMES = Map.ofEntries(
            Map.entry("Exp", "EXPRESS"),
            Map.entry("SF", "SUPERFAST"),
            Map.entry("Pass", "PASSENGER"),
            Map.entry("MEMU", "MEMU"),
            Map.entry("Mail", "MAIL"),
            Map.entry("Raj", "RAJDHANI"),
            Map.entry("Drnt", "DURONTO"),
            Map.entry("Shtb", "SHATABDI"),
            Map.entry("JShtb", "JAN SHATABDI"),
            Map.entry("GR", "GARIB RATH"),
            Map.entry("SKr", "SAMPARK KRANTI"));

    private final ObjectMapper mapper;
    private final Resource trainsFile;
    private final Resource schedulesFile;

    public DatameetTimetableSource(ObjectMapper mapper,
            @Value("${app.timetable.trains-file:file:data/trains.json}") Resource trainsFile,
            @Value("${app.timetable.schedules-file:file:data/schedules.json}") Resource schedulesFile) {
        this.mapper = mapper;
        this.trainsFile = trainsFile;
        this.schedulesFile = schedulesFile;
    }

    @Override
    public List<TrainRecord> trains() {
        if (!trainsFile.exists() || !schedulesFile.exists()) {
            log.warn("Train data files not found ({} and {}). Run scripts/fetch-data.sh. Starting with no trains.",
                    trainsFile.getDescription(), schedulesFile.getDescription());
            return List.of();
        }
        try {
            Map<String, String[]> info = readTrainInfo();
            Map<String, List<Row>> rows = readSchedules();
            List<TrainRecord> result = new ArrayList<>();
            for (Map.Entry<String, List<Row>> e : rows.entrySet()) {
                toRecord(e.getKey(), info.get(e.getKey()), e.getValue()).ifPresent(result::add);
            }
            log.info("Read {} trains from the timetable files", result.size());
            return result;
        } catch (IOException ex) {
            throw new UncheckedIOException("Could not read train data", ex);
        }
    }

    /** number to {name, type} from trains.json. */
    private Map<String, String[]> readTrainInfo() throws IOException {
        Map<String, String[]> info = new LinkedHashMap<>();
        try (InputStream in = trainsFile.getInputStream()) {
            for (JsonNode feature : mapper.readTree(in).path("features")) {
                JsonNode p = feature.path("properties");
                info.put(p.path("number").asText(), new String[] { p.path("name").asText(), p.path("type").asText() });
            }
        }
        return info;
    }

    /** Streams the large schedules file, grouped by train number. */
    private Map<String, List<Row>> readSchedules() throws IOException {
        Map<String, List<Row>> byTrain = new LinkedHashMap<>();
        try (InputStream in = schedulesFile.getInputStream(); JsonParser parser = mapper.getFactory().createParser(in)) {
            if (parser.nextToken() != JsonToken.START_ARRAY) {
                throw new IOException("schedules file must be a JSON array");
            }
            while (parser.nextToken() == JsonToken.START_OBJECT) {
                JsonNode n = mapper.readTree(parser);
                LocalTime arrival = time(n.path("arrival"));
                LocalTime departure = time(n.path("departure"));
                if (arrival == null && departure == null) {
                    continue; // no time at all, nothing to show
                }
                byTrain.computeIfAbsent(n.path("train_number").asText(), k -> new ArrayList<>())
                        .add(new Row(n.path("id").asLong(), n.path("train_name").asText(),
                                n.path("station_code").asText(), arrival, departure,
                                Math.max(n.path("day").asInt(1) - 1, 0)));
            }
        }
        return byTrain;
    }

    private java.util.Optional<TrainRecord> toRecord(String number, String[] info, List<Row> rows) {
        if (rows.size() < 2) {
            return java.util.Optional.empty();
        }
        rows.sort(Comparator.comparingLong(Row::id));
        List<StopRecord> route = new ArrayList<>();
        for (int i = 0; i < rows.size(); i++) {
            Row r = rows.get(i);
            boolean first = i == 0;
            boolean last = i == rows.size() - 1;
            // First stop has no arrival, last stop has no departure.
            LocalTime arrival = first ? null : r.arrival();
            LocalTime departure = last ? null : r.departure();
            if (first && departure == null) {
                departure = r.arrival(); // the source only gave one time for this stop
            }
            if (last && arrival == null) {
                arrival = r.departure();
            }
            if (arrival == null && departure == null) {
                continue;
            }
            route.add(new StopRecord(r.station(), arrival, departure, null, r.dayOffset()));
        }
        String name = info != null ? info[0] : rows.get(0).trainName();
        String type = info != null ? readableType(info[1]) : "OTHER";
        return java.util.Optional.of(new TrainRecord(number, name, type, null, route));
    }

    private static String readableType(String code) {
        return TYPE_NAMES.getOrDefault(code, code.isBlank() ? "OTHER" : code.toUpperCase());
    }

    private static LocalTime time(JsonNode node) {
        String t = node.asText("None");
        return t.equals("None") || t.length() < 5 ? null : LocalTime.parse(t.substring(0, 5));
    }

    private record Row(long id, String trainName, String station, LocalTime arrival, LocalTime departure,
            int dayOffset) {
    }
}

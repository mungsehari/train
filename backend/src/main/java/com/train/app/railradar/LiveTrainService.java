package com.train.app.railradar;

import com.fasterxml.jackson.databind.JsonNode;
import com.train.app.train.TrainDetailDto;
import java.util.Optional;
import org.springframework.stereotype.Service;

/** What the rest of the app uses from RailRadar. Every method falls back to "not available". */
@Service
public class LiveTrainService {

    private final RailRadarClient client;

    public LiveTrainService(RailRadarClient client) {
        this.client = client;
    }

    public boolean enabled() {
        return client.enabled();
    }

    /** Timetable details of a train from RailRadar, if it is on and knows the train. */
    public Optional<TrainDetailDto> detail(String number) {
        return client.train(number).map(RailRadarMapper::toDetail).filter(d -> !d.route().isEmpty());
    }

    public LiveTrainDto live(String number) {
        int left = client.callsLeftThisMonth();
        if (!client.enabled()) {
            return LiveTrainDto.unavailable(null);
        }
        Optional<JsonNode> body = client.live(number);
        if (body.isEmpty()) {
            return LiveTrainDto.unavailable(left);
        }
        JsonNode d = body.get().path("data");
        JsonNode loc = d.path("currentLocation");
        JsonNode next = d.path("nextHalt");
        return new LiveTrainDto(
                true,
                text(d.path("status")),
                d.has("delayMinutes") ? d.path("delayMinutes").asInt() : null,
                text(loc.path("stationCode")),
                text(loc.path("stationName")),
                text(loc.path("status")),
                text(next.path("stationCode")),
                text(next.path("stationName")),
                loc.has("segmentProgress") ? loc.path("segmentProgress").asDouble() : null,
                loc.has("speedKmh") ? loc.path("speedKmh").asInt() : null,
                text(d.path("trackingMode")),
                text(d.path("lastUpdatedAt")),
                client.callsLeftThisMonth());
    }

    private static String text(JsonNode n) {
        return n.isMissingNode() || n.isNull() || n.asText().isBlank() ? null : n.asText();
    }
}

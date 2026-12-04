package com.train.app.railradar;

import com.fasterxml.jackson.databind.JsonNode;
import com.train.app.train.TrainDetailDto;
import com.train.app.train.TrainDetailDto.RouteStopDto;
import java.util.ArrayList;
import java.util.List;
import java.util.Locale;

/** Turns RailRadar answers into the shapes this app uses. */
final class RailRadarMapper {

    static final String SOURCE = "RAILRADAR";
    private static final List<String> WEEK = List.of("mon", "tue", "wed", "thu", "fri", "sat", "sun");

    private RailRadarMapper() {
    }

    /** From the answer of /trains/{number}. */
    static TrainDetailDto toDetail(JsonNode body) {
        JsonNode data = body.path("data");
        JsonNode train = data.path("train");

        List<Boolean> runDays = null;
        if (train.path("runDays").isArray() && !train.path("runDays").isEmpty()) {
            List<String> days = new ArrayList<>();
            train.path("runDays").forEach(d -> days.add(d.asText().toLowerCase(Locale.ROOT)));
            runDays = WEEK.stream().map(days::contains).toList();
        }

        List<RouteStopDto> route = new ArrayList<>();
        for (JsonNode r : data.path("route")) {
            JsonNode station = r.path("station");
            int day = r.has("arrivalDay") ? r.path("arrivalDay").asInt(1) : r.path("departureDay").asInt(1);
            route.add(new RouteStopDto(
                    station.path("code").asText(),
                    station.path("name").asText(),
                    text(r.path("arrival")),
                    text(r.path("departure")),
                    text(r.path("platform")),
                    Math.max(day - 1, 0),
                    r.has("isHalt") ? r.path("isHalt").asBoolean() : null));
        }
        return new TrainDetailDto(
                train.path("number").asText(),
                train.path("name").asText(),
                train.path("type").asText("").toUpperCase(Locale.ROOT),
                runDays,
                route,
                text(train.path("coachPosition")),
                SOURCE);
    }

    private static String text(JsonNode n) {
        return n.isMissingNode() || n.isNull() || n.asText().isBlank() ? null : n.asText();
    }
}

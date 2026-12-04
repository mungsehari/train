package com.train.app.train;

import java.util.List;

/**
 * runDays: seven booleans, Monday first. Null when the source does not know the run days.
 * source: where the data came from, so the app can say how fresh it is.
 * coachPosition: coach order from the engine, for example "ENG-B1-B2-A1". Null when unknown.
 */
public record TrainDetailDto(String number, String name, String type, List<Boolean> runDays,
        List<RouteStopDto> route, String coachPosition, String source) {

    /** halt: true if the train stops here. Null when the source does not say. platform may be null. */
    public record RouteStopDto(String stationCode, String stationName, String arrival, String departure,
            String platform, int dayOffset, Boolean halt) {
    }
}

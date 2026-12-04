package com.train.app.transit;

import java.util.List;

/**
 * One local train or metro line. Loaded from data/transit.json.
 * firstTrain and lastTrain are "HH:mm" at the first station. A lastTrain before firstTrain means after midnight.
 */
public record TransitLine(
        String id,
        String mode,
        String city,
        String name,
        String color,
        String operator,
        String firstTrain,
        String lastTrain,
        int peakHeadwayMinutes,
        int offPeakHeadwayMinutes,
        double minutesPerStop,
        boolean verified,
        List<String> stops) {
}

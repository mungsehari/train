package com.train.app.railradar;

/**
 * Live running status of a train.
 * status: not-started, running, completed or similar, as the source says.
 * delayMinutes: minutes late, negative if early, null if unknown.
 * freshness: how old the data is, from the source (LIVE, RECENT or STALE) or null.
 */
public record LiveTrainDto(
        boolean available,
        String status,
        Integer delayMinutes,
        String currentStationCode,
        String currentStation,
        String currentState,
        String nextHaltCode,
        String nextHalt,
        Double segmentProgress,
        Integer speedKmh,
        String trackingMode,
        String lastUpdated,
        Integer callsLeftThisMonth) {

    static LiveTrainDto unavailable(Integer callsLeft) {
        return new LiveTrainDto(false, null, null, null, null, null, null, null, null, null, null, null, callsLeft);
    }
}

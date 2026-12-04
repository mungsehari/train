package com.train.app.board;

/**
 * One train row on a station board. Times are "HH:mm" or null.
 * kind: ORIGINATES (starts here), TERMINATES (ends here), HALTS (stops and moves on),
 * PASSES (goes through without stopping). platform is null when the source does not know it.
 */
public record BoardEntryDto(
        String trainNumber,
        String trainName,
        String trainType,
        String origin,
        String destination,
        String arrival,
        String departure,
        String platform,
        String kind,
        int minutesFromNow) {
}

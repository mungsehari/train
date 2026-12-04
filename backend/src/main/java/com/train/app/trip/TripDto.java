package com.train.app.trip;

/**
 * One train that goes from one station to another.
 * arrivalDayDiff: 0 if it reaches the same day it leaves, 1 for next day.
 */
public record TripDto(
        String trainNumber,
        String trainName,
        String trainType,
        String fromStation,
        String toStation,
        String departure,
        String arrival,
        String platform,
        int durationMinutes,
        int arrivalDayDiff) {
}

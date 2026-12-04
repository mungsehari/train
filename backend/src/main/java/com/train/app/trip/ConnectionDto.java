package com.train.app.trip;

/** A journey with one change: take the first train to the change station, then the second train. */
public record ConnectionDto(
        TripLeg first,
        TripLeg second,
        String changeStation,
        int layoverMinutes,
        int totalMinutes,
        int arrivalDayDiff) {

    public record TripLeg(
            String trainNumber,
            String trainName,
            String trainType,
            String fromStation,
            String toStation,
            String departure,
            String arrival) {
    }
}

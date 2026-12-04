package com.train.app.station;

public record StationDto(String code, String name, String state, Double distanceKm) {

    public static StationDto from(Station s) {
        return new StationDto(s.getCode(), s.getName(), s.getState(), null);
    }

    public static StationDto from(Station s, double distanceKm) {
        return new StationDto(s.getCode(), s.getName(), s.getState(), Math.round(distanceKm * 10) / 10.0);
    }
}

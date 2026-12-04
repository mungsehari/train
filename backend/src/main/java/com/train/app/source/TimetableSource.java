package com.train.app.source;

import java.time.LocalTime;
import java.util.List;

/**
 * Where train timetables come from. The app only talks to this interface.
 * Stations are not part of it: they are loaded separately by StationDataLoader.
 * To use a real feed, write another implementation of this interface.
 */
public interface TimetableSource {

    List<TrainRecord> trains();

    /** A train with its full route, in station order. runDays is null if unknown. platform may be null. */
    record TrainRecord(String number, String name, String type, Integer runDays, List<StopRecord> route) {
    }

    /** dayOffset: days after the train left its first station. */
    record StopRecord(String stationCode, LocalTime arrival, LocalTime departure, String platform,
            int dayOffset) {
    }
}

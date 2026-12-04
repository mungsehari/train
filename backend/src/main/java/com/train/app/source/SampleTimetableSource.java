package com.train.app.source;

import com.train.app.train.Train;
import java.time.DayOfWeek;
import java.time.LocalTime;
import java.util.List;
import org.springframework.boot.autoconfigure.condition.ConditionalOnProperty;
import org.springframework.stereotype.Component;

/**
 * SAMPLE train times, made up. Only active with app.timetable.source=sample (for tests and demos).
 * It only refers to stations by code. The stations themselves come from the station data file.
 */
@ConditionalOnProperty(name = "app.timetable.source", havingValue = "sample")
@Component
public class SampleTimetableSource implements TimetableSource {

    private static final int MON_SAT = Train.mask(DayOfWeek.MONDAY, DayOfWeek.TUESDAY, DayOfWeek.WEDNESDAY,
            DayOfWeek.THURSDAY, DayOfWeek.FRIDAY, DayOfWeek.SATURDAY);
    private static final int MWF = Train.mask(DayOfWeek.MONDAY, DayOfWeek.WEDNESDAY, DayOfWeek.FRIDAY);

    @Override
    public List<TrainRecord> trains() {
        return List.of(
                train("12123", "Deccan Queen", "SUPERFAST", Train.DAILY,
                        first("PUNE", "07:15", "1"), stop("LNL", "08:07", "08:09", "2"),
                        stop("KYN", "09:18", "09:20", "3"), stop("TNA", "09:48", "09:50", "4"),
                        stop("DR", "10:10", "10:12", "5"), last("CSTM", "10:25", "6")),
                train("11029", "Koyna Express", "EXPRESS", Train.DAILY,
                        first("CSTM", "08:40", "14"), stop("DR", "08:52", "08:54", "8"),
                        stop("TNA", "09:10", "09:12", "5"), stop("KYN", "09:38", "09:40", "2"),
                        stop("LNL", "10:55", "10:57", "1"), last("PUNE", "12:20", "3")),
                train("12127", "Intercity Express", "SUPERFAST", Train.DAILY,
                        first("CSTM", "06:40", "12"), stop("DR", "06:52", "06:54", "9"),
                        stop("TNA", "07:10", "07:12", "5"), stop("KYN", "07:35", "07:37", "3"),
                        last("PUNE", "10:25", "2")),
                train("22105", "Indrayani Express", "EXPRESS", Train.DAILY,
                        first("PUNE", "17:25", "2"), stop("LNL", "18:15", "18:17", "1"),
                        stop("KYN", "19:25", "19:27", "4"), stop("TNA", "19:55", "19:57", "5"),
                        stop("DR", "20:15", "20:17", "6"), last("CSTM", "20:30", "7")),
                train("12111", "Amravati Express", "EXPRESS", Train.DAILY,
                        first("CSTM", "21:30", "10"), stop("DR", "21:42", "21:44", "7"),
                        stop("TNA", "22:00", "22:02", "4"), stop("KYN", "22:25", "22:27", "2"),
                        next("NK", "00:15", "00:17", "1"), next("BSL", "03:20", "03:25", "3"),
                        nextLast("NGP", "09:45", "4")),
                train("12289", "Nagpur Duronto", "DURONTO", MWF,
                        first("CSTM", "20:00", "18"), stop("KYN", "20:50", "20:52", "3"),
                        nextLast("NGP", "08:30", "2")),
                train("12009", "Shatabdi Express", "SHATABDI", MON_SAT,
                        first("BCT", "06:25", "2"), stop("BVI", "06:44", "06:46", "4"),
                        stop("ST", "09:10", "09:15", "1"), stop("BRC", "10:55", "11:00", "3"),
                        last("ADI", "12:30", "5")),
                train("12010", "Shatabdi Express", "SHATABDI", MON_SAT,
                        first("ADI", "14:40", "4"), stop("BRC", "16:10", "16:15", "2"),
                        stop("ST", "17:55", "18:00", "3"), stop("BVI", "20:20", "20:22", "5"),
                        last("BCT", "20:45", "3")),
                train("12933", "Karnavati Express", "SUPERFAST", Train.DAILY,
                        first("BCT", "22:30", "3"), stop("BVI", "22:48", "22:50", "2"),
                        next("ST", "01:40", "01:45", "1"), next("BRC", "03:25", "03:30", "2"),
                        nextLast("ADI", "05:30", "6")));
    }

    private static TrainRecord train(String number, String name, String type, int runDays, StopRecord... route) {
        return new TrainRecord(number, name, type, runDays, List.of(route));
    }

    private static StopRecord first(String code, String departure, String platform) {
        return new StopRecord(code, null, LocalTime.parse(departure), platform, 0);
    }

    private static StopRecord stop(String code, String arrival, String departure, String platform) {
        return new StopRecord(code, LocalTime.parse(arrival), LocalTime.parse(departure), platform, 0);
    }

    private static StopRecord last(String code, String arrival, String platform) {
        return new StopRecord(code, LocalTime.parse(arrival), null, platform, 0);
    }

    private static StopRecord next(String code, String arrival, String departure, String platform) {
        return new StopRecord(code, LocalTime.parse(arrival), LocalTime.parse(departure), platform, 1);
    }

    private static StopRecord nextLast(String code, String arrival, String platform) {
        return new StopRecord(code, LocalTime.parse(arrival), null, platform, 1);
    }
}

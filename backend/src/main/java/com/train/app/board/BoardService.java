package com.train.app.board;

import com.train.app.schedule.TrainStop;
import com.train.app.schedule.TrainStopRepository;
import com.train.app.station.Station;
import com.train.app.station.StationDto;
import com.train.app.station.StationRepository;
import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalTime;
import java.time.format.DateTimeFormatter;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class BoardService {

    static final DateTimeFormatter HHMM = DateTimeFormatter.ofPattern("HH:mm");
    private static final int TODAY_LOOKBACK_MINUTES = 10;
    private static final int DAY_MINUTES = 24 * 60;

    private final StationRepository stations;
    private final TrainStopRepository stops;
    private final Clock clock;

    public BoardService(StationRepository stations, TrainStopRepository stops, Clock clock) {
        this.stations = stations;
        this.stops = stops;
        this.clock = clock;
    }

    /**
     * Trains at a station that run on the given date.
     * Today (or no date): from (from, default now) minus 10 min, up to {@code hours} ahead; wraps past midnight.
     * Another date: the whole day from 00:00.
     */
    @Transactional(readOnly = true)
    public StationBoardDto board(String code, LocalDate date, LocalTime from, int hours) {
        Station station = stations.findById(code.toUpperCase())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Unknown station " + code));

        LocalDate today = LocalDate.now(clock);
        LocalDate day = Optional.ofNullable(date).orElse(today);
        boolean isToday = day.equals(today);
        LocalTime start = !isToday ? LocalTime.MIDNIGHT : from != null ? from : LocalTime.now(clock);
        int lookback = isToday ? TODAY_LOOKBACK_MINUTES : 0;
        int windowMinutes = isToday ? Math.min(Math.max(hours, 1), 24) * 60 : DAY_MINUTES;

        List<TrainStop> atStation = stops.findByStationCode(station.getCode());
        Map<String, List<TrainStop>> routes = stops
                .findByTrainNumberIn(atStation.stream().map(s -> s.getTrain().getNumber()).distinct().toList())
                .stream()
                .collect(Collectors.groupingBy(s -> s.getTrain().getNumber()));

        List<BoardEntryDto> entries = atStation.stream()
                .map(s -> toEntry(s, routes.get(s.getTrain().getNumber()), day, start, lookback))
                .flatMap(Optional::stream)
                .filter(e -> e.minutesFromNow() <= windowMinutes)
                .sorted(Comparator.comparingInt(BoardEntryDto::minutesFromNow))
                .toList();

        return new StationBoardDto(
                new StationDto(station.getCode(), station.getName(), station.getState(), null),
                day.toString(),
                start.format(HHMM),
                entries);
    }

    private Optional<BoardEntryDto> toEntry(TrainStop s, List<TrainStop> route, LocalDate day, LocalTime start,
            int lookback) {
        LocalTime key = s.getArrival() != null ? s.getArrival() : s.getDeparture();
        int diff = minutes(key) - minutes(start);
        boolean wrapped = diff < -lookback;
        LocalDate eventDate = wrapped ? day.plusDays(1) : day;

        // The train must have left its first station on (eventDate - dayOffset).
        LocalDate originDate = eventDate.minusDays(s.getDayOffset());
        if (!s.getTrain().runsOn(originDate.getDayOfWeek())) {
            return Optional.empty();
        }

        int offset = wrapped ? diff + DAY_MINUTES : diff;
        String kind = s.getArrival() == null ? "ORIGINATES"
                : s.getDeparture() == null ? "TERMINATES"
                : s.isHalt() ? "HALTS" : "PASSES";
        return Optional.of(new BoardEntryDto(
                s.getTrain().getNumber(),
                s.getTrain().getName(),
                s.getTrain().getType(),
                route.get(0).getStation().getName(),
                route.get(route.size() - 1).getStation().getName(),
                fmt(s.getArrival()),
                fmt(s.getDeparture()),
                s.getPlatform(),
                kind,
                offset));
    }

    public static String fmt(LocalTime t) {
        return t == null ? null : t.format(HHMM);
    }

    private static int minutes(LocalTime t) {
        return t.getHour() * 60 + t.getMinute();
    }
}

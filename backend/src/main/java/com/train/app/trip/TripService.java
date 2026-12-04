package com.train.app.trip;

import com.train.app.board.BoardService;
import com.train.app.schedule.TrainStop;
import com.train.app.schedule.TrainStopRepository;
import com.train.app.station.Station;
import com.train.app.station.StationRepository;
import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.Comparator;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

@Service
public class TripService {

    private static final int DAY_MINUTES = 24 * 60;
    private static final int TODAY_LOOKBACK_MINUTES = 10;

    private final StationRepository stations;
    private final TrainStopRepository stops;
    private final Clock clock;

    public TripService(StationRepository stations, TrainStopRepository stops, Clock clock) {
        this.stations = stations;
        this.stops = stops;
        this.clock = clock;
    }

    /** Trains that leave {@code from} on {@code date} and later reach {@code to}. Today hides trains already gone. */
    @Transactional(readOnly = true)
    public List<TripDto> between(String from, String to, LocalDate date) {
        Station a = station(from);
        Station b = station(to);
        if (a.getCode().equals(b.getCode())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "From and to are the same station");
        }
        LocalDate today = LocalDate.now(clock);
        LocalDate day = Optional.ofNullable(date).orElse(today);
        int nowMinutes = day.equals(today) ? minutes(LocalTime.now(clock)) - TODAY_LOOKBACK_MINUTES : -1;

        Map<String, TrainStop> atTo = stops.findByStationCode(b.getCode()).stream()
                .filter(TrainStop::isHalt)
                // A circular train can visit a station twice. Keep its last visit.
                .collect(Collectors.toMap(s -> s.getTrain().getNumber(), Function.identity(),
                        (x, y) -> x.getStopOrder() >= y.getStopOrder() ? x : y));

        return stops.findByStationCode(a.getCode()).stream()
                .filter(s -> s.getDeparture() != null && s.isHalt())
                .filter(s -> atTo.containsKey(s.getTrain().getNumber()))
                .filter(s -> atTo.get(s.getTrain().getNumber()).getStopOrder() > s.getStopOrder())
                .filter(s -> s.getTrain().runsOn(day.minusDays(s.getDayOffset()).getDayOfWeek()))
                .filter(s -> minutes(s.getDeparture()) >= nowMinutes)
                .map(s -> toTrip(s, atTo.get(s.getTrain().getNumber())))
                .sorted(Comparator.comparing(TripDto::departure))
                .toList();
    }

    private TripDto toTrip(TrainStop from, TrainStop to) {
        int dep = from.getDayOffset() * DAY_MINUTES + minutes(from.getDeparture());
        int arr = to.getDayOffset() * DAY_MINUTES + minutes(to.getArrival());
        return new TripDto(
                from.getTrain().getNumber(),
                from.getTrain().getName(),
                from.getTrain().getType(),
                from.getStation().getName(),
                to.getStation().getName(),
                BoardService.fmt(from.getDeparture()),
                BoardService.fmt(to.getArrival()),
                from.getPlatform(),
                arr - dep,
                to.getDayOffset() - from.getDayOffset());
    }

    private Station station(String code) {
        return stations.findById(code.toUpperCase())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Unknown station " + code));
    }

    private static int minutes(LocalTime t) {
        return t.getHour() * 60 + t.getMinute();
    }
}

package com.train.app.trip;

import com.train.app.board.BoardService;
import com.train.app.schedule.TrainStop;
import com.train.app.schedule.TrainStopRepository;
import com.train.app.station.Station;
import com.train.app.station.StationRepository;
import com.train.app.trip.ConnectionDto.TripLeg;
import java.time.Clock;
import java.time.LocalDate;
import java.time.LocalTime;
import java.util.ArrayList;
import java.util.Comparator;
import java.util.HashMap;
import java.util.List;
import java.util.Map;
import java.util.Optional;
import java.util.stream.Collectors;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Service;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.server.ResponseStatusException;

/** Finds journeys with exactly one change, when no direct train is enough. */
@Service
public class ConnectionService {

    private static final int DAY_MINUTES = 24 * 60;
    private static final int MIN_LAYOVER = 20;
    private static final int MAX_LAYOVER = 6 * 60;
    private static final int MAX_TOTAL = 48 * 60;
    private static final int TODAY_LOOKBACK_MINUTES = 10;
    private static final int LIMIT = 15;

    private final StationRepository stations;
    private final TrainStopRepository stops;
    private final Clock clock;

    public ConnectionService(StationRepository stations, TrainStopRepository stops, Clock clock) {
        this.stations = stations;
        this.stops = stops;
        this.clock = clock;
    }

    /** A stop of the second train where you can board, and its stop at the destination. */
    private record Second(TrainStop board, TrainStop destination) {
    }

    @Transactional(readOnly = true)
    public List<ConnectionDto> connecting(String from, String to, LocalDate date) {
        Station a = station(from);
        Station b = station(to);
        if (a.getCode().equals(b.getCode())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "From and to are the same station");
        }
        LocalDate today = LocalDate.now(clock);
        LocalDate day = Optional.ofNullable(date).orElse(today);
        int nowMinutes = day.equals(today) ? minutes(LocalTime.now(clock)) - TODAY_LOOKBACK_MINUTES : -1;

        Map<String, List<Second>> boardableFor = secondLegs(b);

        List<TrainStop> atA = stops.findByStationCode(a.getCode()).stream()
                .filter(s -> s.getDeparture() != null && s.isHalt())
                .filter(s -> s.getTrain().runsOn(day.minusDays(s.getDayOffset()).getDayOfWeek()))
                .filter(s -> minutes(s.getDeparture()) >= nowMinutes)
                .toList();
        Map<String, List<TrainStop>> routes = routes(atA);

        Map<String, ConnectionDto> best = new HashMap<>();
        for (TrainStop first : atA) {
            for (TrainStop x : routes.get(first.getTrain().getNumber())) {
                if (x.getStopOrder() <= first.getStopOrder() || x.getArrival() == null || !x.isHalt()) {
                    continue;
                }
                String code = x.getStation().getCode();
                if (code.equals(a.getCode()) || code.equals(b.getCode())) {
                    continue;
                }
                for (Second second : boardableFor.getOrDefault(code, List.of())) {
                    if (second.board().getTrain().getNumber().equals(first.getTrain().getNumber())) {
                        continue;
                    }
                    combine(first, x, second, day).ifPresent(c -> {
                        String key = c.first().trainNumber() + ">" + c.second().trainNumber();
                        ConnectionDto old = best.get(key);
                        if (old == null || c.totalMinutes() < old.totalMinutes()) {
                            best.put(key, c);
                        }
                    });
                }
            }
        }
        return best.values().stream()
                .sorted(Comparator.comparingInt(ConnectionDto::totalMinutes)
                        .thenComparing(c -> c.first().departure()))
                .limit(LIMIT)
                .toList();
    }

    /** Station code to the places a train can be boarded there to reach the destination. */
    private Map<String, List<Second>> secondLegs(Station destination) {
        List<TrainStop> atDestination = stops.findByStationCode(destination.getCode()).stream()
                .filter(s -> s.getArrival() != null && s.isHalt())
                .toList();
        Map<String, List<TrainStop>> routes = routes(atDestination);
        Map<String, List<Second>> result = new HashMap<>();
        for (TrainStop end : atDestination) {
            for (TrainStop board : routes.get(end.getTrain().getNumber())) {
                if (board.getStopOrder() >= end.getStopOrder() || board.getDeparture() == null
                        || !board.isHalt()) {
                    continue;
                }
                result.computeIfAbsent(board.getStation().getCode(), k -> new ArrayList<>())
                        .add(new Second(board, end));
            }
        }
        return result;
    }

    private Map<String, List<TrainStop>> routes(List<TrainStop> atStation) {
        List<String> numbers = atStation.stream().map(s -> s.getTrain().getNumber()).distinct().toList();
        if (numbers.isEmpty()) {
            return Map.of();
        }
        return stops.findByTrainNumberIn(numbers).stream()
                .collect(Collectors.groupingBy(s -> s.getTrain().getNumber()));
    }

    /**
     * Times are minutes counted from midnight of the travel day. The second train is the earliest run that
     * leaves the change station after the layover and runs on that day.
     */
    private Optional<ConnectionDto> combine(TrainStop first, TrainStop change, Second second, LocalDate day) {
        int departA = minutes(first.getDeparture());
        int arriveX = (change.getDayOffset() - first.getDayOffset()) * DAY_MINUTES + minutes(change.getArrival());

        TrainStop board = second.board();
        TrainStop end = second.destination();
        int rideSecond = (end.getDayOffset() - board.getDayOffset()) * DAY_MINUTES + minutes(end.getArrival())
                - minutes(board.getDeparture());
        if (rideSecond <= 0) {
            return Optional.empty();
        }

        for (int e = 0; e <= 3; e++) {
            int departX = e * DAY_MINUTES + minutes(board.getDeparture());
            int wait = departX - arriveX;
            if (wait < MIN_LAYOVER) {
                continue;
            }
            if (wait > MAX_LAYOVER) {
                return Optional.empty();
            }
            LocalDate origin2 = day.plusDays(e).minusDays(board.getDayOffset());
            if (!board.getTrain().runsOn(origin2.getDayOfWeek())) {
                continue;
            }
            int arriveB = departX + rideSecond;
            int total = arriveB - departA;
            if (total > MAX_TOTAL) {
                return Optional.empty();
            }
            return Optional.of(new ConnectionDto(
                    leg(first, change.getStation().getName(), change.getArrival()),
                    new TripLeg(board.getTrain().getNumber(), board.getTrain().getName(),
                            board.getTrain().getType(), board.getStation().getName(),
                            end.getStation().getName(), BoardService.fmt(board.getDeparture()),
                            BoardService.fmt(end.getArrival())),
                    change.getStation().getName(),
                    wait,
                    total,
                    arriveB / DAY_MINUTES));
        }
        return Optional.empty();
    }

    private static TripLeg leg(TrainStop first, String toName, LocalTime arrival) {
        return new TripLeg(first.getTrain().getNumber(), first.getTrain().getName(), first.getTrain().getType(),
                first.getStation().getName(), toName, BoardService.fmt(first.getDeparture()),
                BoardService.fmt(arrival));
    }

    private Station station(String code) {
        return stations.findById(code.toUpperCase())
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Unknown station " + code));
    }

    private static int minutes(LocalTime t) {
        return t.getHour() * 60 + t.getMinute();
    }
}

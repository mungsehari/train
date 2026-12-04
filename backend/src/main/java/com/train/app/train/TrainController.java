package com.train.app.train;

import com.train.app.board.BoardService;
import com.train.app.railradar.LiveTrainService;
import com.train.app.schedule.TrainStop;
import com.train.app.schedule.TrainStopRepository;
import java.util.List;
import java.util.Optional;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/trains")
public class TrainController {

    private final TrainRepository trains;
    private final TrainStopRepository stops;
    private final LiveTrainService live;

    public TrainController(TrainRepository trains, TrainStopRepository stops, LiveTrainService live) {
        this.trains = trains;
        this.stops = stops;
        this.live = live;
    }

    /** Search by train number or name. */
    @GetMapping
    @Transactional(readOnly = true)
    public List<TrainSummaryDto> search(@RequestParam(defaultValue = "") String q) {
        String term = q.trim().toLowerCase();
        if (term.isEmpty()) {
            return List.of();
        }
        return trains.findAll().stream()
                .filter(t -> t.getNumber().contains(term) || t.getName().toLowerCase().contains(term))
                .limit(20)
                .map(t -> {
                    List<TrainStop> route = stops.findByTrainNumber(t.getNumber());
                    return new TrainSummaryDto(t.getNumber(), t.getName(), t.getType(),
                            route.get(0).getStation().getName(),
                            route.get(route.size() - 1).getStation().getName());
                })
                .toList();
    }

    @GetMapping("/{number}")
    @Transactional(readOnly = true)
    public TrainDetailDto detail(@PathVariable String number) {
        // RailRadar has newer data, platforms, run days and halts. Use it when it is on, else our own.
        Optional<TrainDetailDto> fresh = live.detail(number);
        if (fresh.isPresent()) {
            return fresh.get();
        }
        Train train = trains.findById(number)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Unknown train " + number));
        List<TrainDetailDto.RouteStopDto> route = stops.findByTrainNumber(number).stream()
                .map(TrainController::toRouteStop)
                .toList();
        List<Boolean> runDays = train.runDaysKnown()
                ? java.util.Arrays.stream(java.time.DayOfWeek.values()).map(train::runsOn).toList()
                : null;
        return new TrainDetailDto(train.getNumber(), train.getName(), train.getType(), runDays, route, null,
                "TIMETABLE_2016");
    }

    private static TrainDetailDto.RouteStopDto toRouteStop(TrainStop s) {
        return new TrainDetailDto.RouteStopDto(
                s.getStation().getCode(),
                s.getStation().getName(),
                BoardService.fmt(s.getArrival()),
                BoardService.fmt(s.getDeparture()),
                s.getPlatform(),
                s.getDayOffset(),
                s.isHalt());
    }
}

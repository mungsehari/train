package com.train.app.trip;

import java.time.LocalDate;
import java.util.List;
import org.springframework.format.annotation.DateTimeFormat;
import org.springframework.format.annotation.DateTimeFormat.ISO;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/trips")
public class TripController {

    private final TripService service;
    private final ConnectionService connections;

    public TripController(TripService service, ConnectionService connections) {
        this.service = service;
        this.connections = connections;
    }

    /** Trains from one station to another. date: yyyy-MM-dd, default today (IST). */
    @GetMapping
    public List<TripDto> between(
            @RequestParam String from,
            @RequestParam String to,
            @RequestParam(required = false) @DateTimeFormat(iso = ISO.DATE) LocalDate date) {
        return service.between(from, to, date);
    }

    /** Journeys with one change, for when there is no good direct train. */
    @GetMapping("/connecting")
    public List<ConnectionDto> connecting(
            @RequestParam String from,
            @RequestParam String to,
            @RequestParam(required = false) @DateTimeFormat(iso = ISO.DATE) LocalDate date) {
        return connections.connecting(from, to, date);
    }
}

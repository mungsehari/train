package com.train.app.station;

import java.util.Comparator;
import java.util.List;
import org.springframework.data.domain.PageRequest;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/stations")
public class StationController {

    private static final double EARTH_RADIUS_KM = 6371.0;
    private static final int SEARCH_LIMIT = 20;
    private static final int POPULAR_LIMIT = 12;

    private final StationRepository stations;
    /** Timetable data does not change while the app runs, so the busiest list is computed once. */
    private volatile List<StationDto> popular;

    public StationController(StationRepository stations) {
        this.stations = stations;
    }

    /** With a query: matching stations. Without: the busiest stations. */
    @GetMapping
    public List<StationDto> search(@RequestParam(defaultValue = "") String q) {
        String term = q.trim();
        if (term.isEmpty()) {
            if (popular == null) {
                popular = stations.findBusiest(PageRequest.of(0, POPULAR_LIMIT)).stream()
                        .map(StationDto::from)
                        .toList();
            }
            return popular;
        }
        return stations.search(term, PageRequest.of(0, SEARCH_LIMIT)).stream().map(StationDto::from).toList();
    }

    /** Closest stations to a point, nearest first. */
    @GetMapping("/nearby")
    public List<StationDto> nearby(
            @RequestParam double lat,
            @RequestParam double lng,
            @RequestParam(defaultValue = "5") int limit) {
        return stations.findByLatitudeNotNullAndLongitudeNotNull().stream()
                .map(s -> StationDto.from(s, distanceKm(lat, lng, s.getLatitude(), s.getLongitude())))
                .sorted(Comparator.comparingDouble(StationDto::distanceKm))
                .limit(Math.min(Math.max(limit, 1), 20))
                .toList();
    }

    static double distanceKm(double lat1, double lng1, double lat2, double lng2) {
        double dLat = Math.toRadians(lat2 - lat1);
        double dLng = Math.toRadians(lng2 - lng1);
        double a = Math.sin(dLat / 2) * Math.sin(dLat / 2)
                + Math.cos(Math.toRadians(lat1)) * Math.cos(Math.toRadians(lat2))
                        * Math.sin(dLng / 2) * Math.sin(dLng / 2);
        return EARTH_RADIUS_KM * 2 * Math.atan2(Math.sqrt(a), Math.sqrt(1 - a));
    }
}

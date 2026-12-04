package com.train.app.community;

import com.train.app.train.TrainRepository;
import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.util.LinkedHashMap;
import java.util.List;
import java.util.Map;
import java.util.Set;
import org.springframework.http.HttpStatus;
import org.springframework.transaction.annotation.Transactional;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

/**
 * Anonymous crowd reports and ratings. There is no login, a device is identified by a random id the app makes.
 * That is easy to fake, so treat the numbers as a hint, not proof. Data is kept in memory and resets on restart.
 */
@RestController
@RequestMapping("/api/trains/{number}")
public class CommunityController {

    static final Set<String> REPORT_TYPES = Set.of("CROWDED", "ON_TIME", "LATE", "CLEAN", "DIRTY");
    private static final int REPORT_WINDOW_HOURS = 3;
    private static final Duration SAME_REPORT_COOLDOWN = Duration.ofHours(1);

    private final TrainRepository trains;
    private final TrainReportRepository reports;
    private final TrainRatingRepository ratings;
    private final Clock clock;

    public CommunityController(TrainRepository trains, TrainReportRepository reports, TrainRatingRepository ratings,
            Clock clock) {
        this.trains = trains;
        this.reports = reports;
        this.ratings = ratings;
        this.clock = clock;
    }

    public record ReportRequest(String type, String deviceId) {
    }

    public record RatingRequest(int stars, String deviceId) {
    }

    @GetMapping("/community")
    public CommunityDto community(@PathVariable String number) {
        requireTrain(number);
        Map<String, Long> counts = new LinkedHashMap<>();
        REPORT_TYPES.stream().sorted().forEach(t -> counts.put(t, 0L));
        Instant since = Instant.now(clock).minus(Duration.ofHours(REPORT_WINDOW_HOURS));
        for (Object[] row : reports.countByType(number, since)) {
            counts.put((String) row[0], (Long) row[1]);
        }
        List<Object[]> summary = ratings.summary(number);
        Object[] row = summary.get(0);
        long count = (Long) row[1];
        Double avg = count == 0 ? null : Math.round(((Double) row[0]) * 10) / 10.0;
        return new CommunityDto(counts, avg, count, REPORT_WINDOW_HOURS);
    }

    @PostMapping("/reports")
    @Transactional
    public CommunityDto report(@PathVariable String number, @RequestBody ReportRequest body) {
        requireTrain(number);
        if (body.type() == null || !REPORT_TYPES.contains(body.type())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Unknown report type");
        }
        String device = validDevice(body.deviceId());
        Instant now = Instant.now(clock);
        if (reports.existsByTrainNumberAndTypeAndDeviceIdAndCreatedAtAfter(number, body.type(), device,
                now.minus(SAME_REPORT_COOLDOWN))) {
            throw new ResponseStatusException(HttpStatus.CONFLICT, "Already reported");
        }
        reports.save(new TrainReport(number, body.type(), device, now));
        return community(number);
    }

    @PostMapping("/rating")
    @Transactional
    public CommunityDto rate(@PathVariable String number, @RequestBody RatingRequest body) {
        requireTrain(number);
        if (body.stars() < 1 || body.stars() > 5) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Stars must be 1 to 5");
        }
        String device = validDevice(body.deviceId());
        ratings.findByTrainNumberAndDeviceId(number, device).ifPresentOrElse(
                r -> r.setStars(body.stars()),
                () -> ratings.save(new TrainRating(number, device, body.stars())));
        ratings.flush();
        return community(number);
    }

    private void requireTrain(String number) {
        if (!trains.existsById(number)) {
            throw new ResponseStatusException(HttpStatus.NOT_FOUND, "Unknown train " + number);
        }
    }

    private static String validDevice(String id) {
        if (id == null || id.length() < 8 || id.length() > 64) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "Bad device id");
        }
        return id;
    }
}

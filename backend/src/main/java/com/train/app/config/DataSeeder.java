package com.train.app.config;

import com.train.app.schedule.TrainStop;
import com.train.app.schedule.TrainStopRepository;
import com.train.app.source.TimetableSource;
import com.train.app.source.TimetableSource.StopRecord;
import com.train.app.source.TimetableSource.TrainRecord;
import com.train.app.station.Station;
import com.train.app.station.StationRepository;
import com.train.app.train.Train;
import com.train.app.train.TrainRepository;
import java.util.ArrayList;
import java.util.List;
import java.util.Map;
import java.util.function.Function;
import java.util.stream.Collectors;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.beans.factory.ObjectProvider;
import org.springframework.boot.CommandLineRunner;
import org.springframework.core.annotation.Order;
import org.springframework.stereotype.Component;

/**
 * Copies trains from the active {@link TimetableSource} into the database at startup.
 * If no source is active (for example production without a feed), no trains are loaded.
 */
@Component
@Order(2)
public class DataSeeder implements CommandLineRunner {

    private static final int BATCH_SIZE = 2000;
    private static final Logger log = LoggerFactory.getLogger(DataSeeder.class);

    private final ObjectProvider<TimetableSource> source;
    private final StationRepository stations;
    private final TrainRepository trains;
    private final TrainStopRepository stops;

    public DataSeeder(ObjectProvider<TimetableSource> source, StationRepository stations, TrainRepository trains,
            TrainStopRepository stops) {
        this.source = source;
        this.stations = stations;
        this.trains = trains;
        this.stops = stops;
    }

    @Override
    public void run(String... args) {
        TimetableSource timetable = source.getIfAvailable();
        if (timetable == null) {
            log.warn("No timetable source active. Stations are loaded but there are no trains.");
            return;
        }
        Map<String, Station> byCode = stations.findAll().stream()
                .collect(Collectors.toMap(Station::getCode, Function.identity()));

        int loaded = 0;
        int skipped = 0;
        List<TrainStop> batch = new ArrayList<>();
        for (TrainRecord r : timetable.trains()) {
            List<String> missing = r.route().stream()
                    .map(StopRecord::stationCode)
                    .filter(c -> !byCode.containsKey(c))
                    .toList();
            if (!missing.isEmpty()) {
                log.warn("Skipping train {}: unknown station codes {}", r.number(), missing);
                skipped++;
                continue;
            }
            Train train = trains.save(new Train(r.number(), r.name(), r.type(), r.runDays()));
            for (int i = 0; i < r.route().size(); i++) {
                StopRecord s = r.route().get(i);
                batch.add(new TrainStop(train, byCode.get(s.stationCode()), i, s.arrival(), s.departure(),
                        s.platform(), s.dayOffset()));
            }
            if (batch.size() >= BATCH_SIZE) {
                stops.saveAll(batch);
                batch.clear();
            }
            loaded++;
        }
        stops.saveAll(batch);
        log.info("Loaded {} trains ({} skipped)", loaded, skipped);
    }
}

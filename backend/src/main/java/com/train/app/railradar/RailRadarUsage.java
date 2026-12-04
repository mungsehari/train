package com.train.app.railradar;

import java.io.IOException;
import java.io.InputStream;
import java.io.OutputStream;
import java.nio.file.Files;
import java.nio.file.Path;
import java.time.YearMonth;
import java.util.Properties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;

/** Counts calls per month in a small file, so the count survives a restart. */
class RailRadarUsage {

    private static final Logger log = LoggerFactory.getLogger(RailRadarUsage.class);

    private final Path file;
    private final int budget;

    RailRadarUsage(Path file, int budget) {
        this.file = file;
        this.budget = budget;
    }

    /** Takes one call from the budget. False if the month is used up. */
    synchronized boolean tryAcquire() {
        String month = YearMonth.now().toString();
        Properties p = load();
        int used = month.equals(p.getProperty("month")) ? Integer.parseInt(p.getProperty("used", "0")) : 0;
        if (used >= budget) {
            return false;
        }
        p.setProperty("month", month);
        p.setProperty("used", String.valueOf(used + 1));
        save(p);
        return true;
    }

    synchronized int remaining() {
        Properties p = load();
        int used = YearMonth.now().toString().equals(p.getProperty("month"))
                ? Integer.parseInt(p.getProperty("used", "0")) : 0;
        return Math.max(budget - used, 0);
    }

    private Properties load() {
        Properties p = new Properties();
        if (Files.exists(file)) {
            try (InputStream in = Files.newInputStream(file)) {
                p.load(in);
            } catch (IOException | NumberFormatException e) {
                log.warn("Could not read {}", file);
            }
        }
        return p;
    }

    private void save(Properties p) {
        try {
            if (file.getParent() != null) {
                Files.createDirectories(file.getParent());
            }
            try (OutputStream out = Files.newOutputStream(file)) {
                p.store(out, "RailRadar calls this month");
            }
        } catch (IOException e) {
            log.warn("Could not save {}", file);
        }
    }
}

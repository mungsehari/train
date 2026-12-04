package com.train.app.railradar;

import com.fasterxml.jackson.databind.JsonNode;
import java.nio.file.Path;
import java.time.Duration;
import java.time.Instant;
import java.util.Map;
import java.util.Optional;
import java.util.concurrent.ConcurrentHashMap;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.boot.web.client.ClientHttpRequestFactories;
import org.springframework.boot.web.client.ClientHttpRequestFactorySettings;
import org.springframework.http.HttpHeaders;
import org.springframework.http.HttpStatus;
import org.springframework.stereotype.Component;
import org.springframework.web.client.RestClient;
import org.springframework.web.client.RestClientResponseException;

/**
 * Calls the RailRadar API. Every call counts against a small monthly quota, so answers are cached
 * and the monthly budget is checked before each call. If anything fails the app falls back to its own data.
 */
@Component
public class RailRadarClient {

    private static final Logger log = LoggerFactory.getLogger(RailRadarClient.class);
    private static final Duration NOT_FOUND_TTL = Duration.ofHours(1);
    private static final Duration RATE_LIMIT_PAUSE = Duration.ofMinutes(1);

    private record Entry(JsonNode body, Instant at, Duration ttl) {
        boolean fresh() {
            return Instant.now().isBefore(at.plus(ttl));
        }
    }

    private final RailRadarProperties props;
    private final RailRadarUsage usage;
    private final RestClient http;
    private final Map<String, Entry> cache = new ConcurrentHashMap<>();
    private volatile Instant pausedUntil = Instant.EPOCH;

    public RailRadarClient(RailRadarProperties props) {
        this.props = props;
        this.usage = new RailRadarUsage(Path.of(props.usageFile()), props.monthlyBudget());
        ClientHttpRequestFactorySettings timeouts = ClientHttpRequestFactorySettings.DEFAULTS
                .withConnectTimeout(Duration.ofSeconds(4))
                .withReadTimeout(Duration.ofSeconds(8));
        this.http = RestClient.builder()
                .baseUrl(props.baseUrl())
                .requestFactory(ClientHttpRequestFactories.get(timeouts))
                .defaultHeader(HttpHeaders.AUTHORIZATION, "Bearer " + props.apiKey())
                .build();
        log.info("RailRadar is {}", props.enabled() ? "on" : "off (no api key)");
    }

    public boolean enabled() {
        return props.enabled();
    }

    public int callsLeftThisMonth() {
        return usage.remaining();
    }

    /** Timetable of a train: route, halts, platforms, run days. Cached for a day. */
    public Optional<JsonNode> train(String number) {
        return get("t:" + number, "/trains/" + number, Duration.ofMinutes(props.timetableCacheMinutes()));
    }

    /** Live status: delay and where the train is now. Cached for a couple of minutes. */
    public Optional<JsonNode> live(String number) {
        return get("l:" + number, "/trains/" + number + "/live", Duration.ofMinutes(props.liveCacheMinutes()));
    }

    private Optional<JsonNode> get(String key, String path, Duration ttl) {
        if (!enabled()) {
            return Optional.empty();
        }
        Entry cached = cache.get(key);
        if (cached != null && cached.fresh()) {
            return Optional.ofNullable(cached.body());
        }
        Optional<JsonNode> stale = Optional.ofNullable(cached).map(Entry::body);
        if (Instant.now().isBefore(pausedUntil)) {
            return stale;
        }
        if (!usage.tryAcquire()) {
            log.warn("RailRadar monthly budget used up, using saved data only");
            return stale;
        }
        try {
            JsonNode body = http.get().uri(path).retrieve().body(JsonNode.class);
            if (body != null && body.path("success").asBoolean(false)) {
                cache.put(key, new Entry(body, Instant.now(), ttl));
                return Optional.of(body);
            }
        } catch (RestClientResponseException e) {
            HttpStatus status = HttpStatus.resolve(e.getStatusCode().value());
            if (status == HttpStatus.NOT_FOUND) {
                cache.put(key, new Entry(null, Instant.now(), NOT_FOUND_TTL));
                return Optional.empty();
            }
            if (status == HttpStatus.TOO_MANY_REQUESTS) {
                pausedUntil = Instant.now().plus(RATE_LIMIT_PAUSE);
            }
            log.warn("RailRadar {} answered {}", path, e.getStatusCode().value());
        } catch (Exception e) {
            log.warn("RailRadar {} failed: {} {}", path, e.getClass().getSimpleName(), rootMessage(e));
        }
        return stale;
    }

    /** The deepest error message, cut short. It never contains the key, which is only in a header. */
    private static String rootMessage(Throwable e) {
        Throwable t = e;
        while (t.getCause() != null) {
            t = t.getCause();
        }
        String m = String.valueOf(t.getMessage());
        return t.getClass().getSimpleName() + ": " + (m.length() > 160 ? m.substring(0, 160) : m);
    }
}

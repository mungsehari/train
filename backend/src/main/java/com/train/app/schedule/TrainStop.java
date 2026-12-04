package com.train.app.schedule;

import com.train.app.station.Station;
import com.train.app.train.Train;
import jakarta.persistence.Entity;
import jakarta.persistence.FetchType;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;
import jakarta.persistence.ManyToOne;
import java.time.LocalTime;

/** One row of a train's timetable: the train at a station, with times. */
@Entity
public class TrainStop {

    @Id
    @GeneratedValue
    private Long id;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    private Train train;

    @ManyToOne(fetch = FetchType.LAZY, optional = false)
    private Station station;

    private int stopOrder;
    /** Null for the first station of the train. */
    private LocalTime arrival;
    /** Null for the last station of the train. */
    private LocalTime departure;
    private String platform;
    /** Days after the train left its first station (0 = same day, 1 = next day). */
    private int dayOffset;

    protected TrainStop() {
    }

    public TrainStop(Train train, Station station, int stopOrder, LocalTime arrival, LocalTime departure,
            String platform, int dayOffset) {
        this.train = train;
        this.station = station;
        this.stopOrder = stopOrder;
        this.arrival = arrival;
        this.departure = departure;
        this.platform = platform;
        this.dayOffset = dayOffset;
    }

    /**
     * True if the train really stops here. A stop with the same arrival and departure time is a pass-through:
     * the source lists every station the train goes through, not only where it halts.
     */
    public boolean isHalt() {
        return arrival == null || departure == null || !arrival.equals(departure);
    }

    public Train getTrain() {
        return train;
    }

    public Station getStation() {
        return station;
    }

    public int getStopOrder() {
        return stopOrder;
    }

    public LocalTime getArrival() {
        return arrival;
    }

    public LocalTime getDeparture() {
        return departure;
    }

    public String getPlatform() {
        return platform;
    }

    public int getDayOffset() {
        return dayOffset;
    }
}

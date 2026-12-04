package com.train.app.community;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;
import java.time.Instant;

/** One "crowded / late / clean" report from a device about a train. */
@Entity
public class TrainReport {

    @Id
    @GeneratedValue
    private Long id;
    private String trainNumber;
    private String type;
    private String deviceId;
    private Instant createdAt;

    protected TrainReport() {
    }

    public TrainReport(String trainNumber, String type, String deviceId, Instant createdAt) {
        this.trainNumber = trainNumber;
        this.type = type;
        this.deviceId = deviceId;
        this.createdAt = createdAt;
    }

    public String getTrainNumber() {
        return trainNumber;
    }

    public String getType() {
        return type;
    }
}

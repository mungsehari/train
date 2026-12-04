package com.train.app.community;

import jakarta.persistence.Entity;
import jakarta.persistence.GeneratedValue;
import jakarta.persistence.Id;
import jakarta.persistence.Table;
import jakarta.persistence.UniqueConstraint;

/** A 1 to 5 star rating. One per device per train, a new rating replaces the old one. */
@Entity
@Table(uniqueConstraints = @UniqueConstraint(columnNames = { "trainNumber", "deviceId" }))
public class TrainRating {

    @Id
    @GeneratedValue
    private Long id;
    private String trainNumber;
    private String deviceId;
    private int stars;

    protected TrainRating() {
    }

    public TrainRating(String trainNumber, String deviceId, int stars) {
        this.trainNumber = trainNumber;
        this.deviceId = deviceId;
        this.stars = stars;
    }

    public void setStars(int stars) {
        this.stars = stars;
    }
}

package com.train.app.station;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;

@Entity
public class Station {

    @Id
    private String code;
    private String name;
    private String state;
    private String zone;
    private String address;
    /** Null when the source has no location for the station. */
    private Double latitude;
    private Double longitude;

    protected Station() {
    }

    public Station(String code, String name, String state, String zone, String address, Double latitude,
            Double longitude) {
        this.code = code;
        this.name = name;
        this.state = state;
        this.zone = zone;
        this.address = address;
        this.latitude = latitude;
        this.longitude = longitude;
    }

    public String getCode() {
        return code;
    }

    public String getName() {
        return name;
    }

    public String getState() {
        return state;
    }

    public String getZone() {
        return zone;
    }

    public String getAddress() {
        return address;
    }

    public Double getLatitude() {
        return latitude;
    }

    public Double getLongitude() {
        return longitude;
    }
}

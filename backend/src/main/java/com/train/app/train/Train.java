package com.train.app.train;

import jakarta.persistence.Entity;
import jakarta.persistence.Id;
import java.time.DayOfWeek;

@Entity
public class Train {

    /** Bit 0 = Monday ... bit 6 = Sunday. */
    public static final int DAILY = 0b1111111;

    @Id
    private String number;
    private String name;
    private String type;
    /** Null when the source does not say which days the train runs. */
    private Integer runDays;

    protected Train() {
    }

    public Train(String number, String name, String type, Integer runDays) {
        this.number = number;
        this.name = name;
        this.type = type;
        this.runDays = runDays;
    }

    /** Builds a run-days mask from days, e.g. mask(MONDAY, FRIDAY). */
    public static int mask(DayOfWeek... days) {
        int m = 0;
        for (DayOfWeek d : days) {
            m |= 1 << (d.getValue() - 1);
        }
        return m;
    }

    /** True if the days are known. If not, the train is assumed to run every day. */
    public boolean runDaysKnown() {
        return runDays != null;
    }

    /** True if the train leaves its first station on this day. Unknown days count as running. */
    public boolean runsOn(DayOfWeek day) {
        return runDays == null || (runDays >> (day.getValue() - 1) & 1) == 1;
    }

    public String getNumber() {
        return number;
    }

    public String getName() {
        return name;
    }

    public String getType() {
        return type;
    }
}

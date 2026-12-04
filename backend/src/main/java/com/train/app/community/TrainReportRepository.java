package com.train.app.community;

import java.time.Instant;
import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface TrainReportRepository extends JpaRepository<TrainReport, Long> {

    boolean existsByTrainNumberAndTypeAndDeviceIdAndCreatedAtAfter(String trainNumber, String type,
            String deviceId, Instant after);

    @Query("select r.type, count(r) from TrainReport r where r.trainNumber = :train and r.createdAt > :after "
            + "group by r.type")
    List<Object[]> countByType(String train, Instant after);
}

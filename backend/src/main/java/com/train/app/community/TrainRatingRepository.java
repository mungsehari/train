package com.train.app.community;

import java.util.List;
import java.util.Optional;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface TrainRatingRepository extends JpaRepository<TrainRating, Long> {

    Optional<TrainRating> findByTrainNumberAndDeviceId(String trainNumber, String deviceId);

    @Query("select avg(r.stars), count(r) from TrainRating r where r.trainNumber = :train")
    List<Object[]> summary(String train);
}

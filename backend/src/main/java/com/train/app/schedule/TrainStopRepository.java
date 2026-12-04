package com.train.app.schedule;

import java.util.List;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;

public interface TrainStopRepository extends JpaRepository<TrainStop, Long> {

    @Query("select s from TrainStop s join fetch s.train join fetch s.station where s.station.code = :code")
    List<TrainStop> findByStationCode(String code);

    @Query("select s from TrainStop s join fetch s.train join fetch s.station "
            + "where s.train.number = :number order by s.stopOrder")
    List<TrainStop> findByTrainNumber(String number);

    @Query("select s from TrainStop s join fetch s.train join fetch s.station "
            + "where s.train.number in :numbers order by s.train.number, s.stopOrder")
    List<TrainStop> findByTrainNumberIn(List<String> numbers);
}

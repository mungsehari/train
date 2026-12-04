package com.train.app.station;

import java.util.List;
import org.springframework.data.domain.Pageable;
import org.springframework.data.jpa.repository.JpaRepository;
import org.springframework.data.jpa.repository.Query;
import org.springframework.data.repository.query.Param;

public interface StationRepository extends JpaRepository<Station, String> {

    /** Matches name, code, state or address. Exact code first, then name starts with, then name contains. */
    @Query("""
            select s from Station s
            where lower(s.name) like lower(concat('%', :q, '%'))
               or lower(s.code) like lower(concat('%', :q, '%'))
               or lower(s.state) like lower(concat('%', :q, '%'))
               or lower(s.address) like lower(concat('%', :q, '%'))
            order by case
                when lower(s.code) = lower(:q) then 0
                when lower(s.name) like lower(concat(:q, '%')) then 1
                when lower(s.name) like lower(concat('%', :q, '%')) then 2
                else 3 end,
              s.name
            """)
    List<Station> search(@Param("q") String q, Pageable page);

    /** Stations where most trains really stop (pass-throughs do not count). No list is hardcoded. */
    @Query("""
            select s from Station s
            order by (select count(t) from TrainStop t where t.station = s
                      and (t.arrival is null or t.departure is null or t.arrival <> t.departure)) desc,
              s.name
            """)
    List<Station> findBusiest(Pageable page);

    List<Station> findByLatitudeNotNullAndLongitudeNotNull();
}

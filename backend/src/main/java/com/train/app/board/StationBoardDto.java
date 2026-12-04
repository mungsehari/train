package com.train.app.board;

import com.train.app.station.StationDto;
import java.util.List;

/** date: the service date as yyyy-MM-dd. asOf: start of the window as HH:mm. */
public record StationBoardDto(StationDto station, String date, String asOf, List<BoardEntryDto> trains) {
}

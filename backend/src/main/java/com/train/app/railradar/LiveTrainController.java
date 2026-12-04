package com.train.app.railradar;

import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RestController;

@RestController
@RequestMapping("/api/trains/{number}/live")
public class LiveTrainController {

    private final LiveTrainService service;

    public LiveTrainController(LiveTrainService service) {
        this.service = service;
    }

    /** Always answers 200. If live data is off or used up, available is false. */
    @GetMapping
    public LiveTrainDto live(@PathVariable String number) {
        return service.live(number);
    }
}

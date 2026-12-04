package com.train.app.transit;

import java.util.List;
import java.util.Set;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.RequestParam;
import org.springframework.web.bind.annotation.RestController;
import org.springframework.web.server.ResponseStatusException;

@RestController
@RequestMapping("/api/transit")
public class TransitController {

    private static final Set<String> MODES = Set.of("LOCAL", "METRO");

    private final TransitService service;

    public TransitController(TransitService service) {
        this.service = service;
    }

    /** note: a warning about how reliable the data is, to show to the user. */
    public record LinesResponse(String note, List<TransitLine> lines) {
    }

    /** All lines with their stations. mode: LOCAL or METRO. city is optional. */
    @GetMapping("/lines")
    public LinesResponse lines(@RequestParam(required = false) String mode,
            @RequestParam(required = false) String city) {
        if (mode != null && !MODES.contains(mode.toUpperCase())) {
            throw new ResponseStatusException(HttpStatus.BAD_REQUEST, "mode must be LOCAL or METRO");
        }
        return new LinesResponse(service.note(), service.lines(mode, city));
    }

    @GetMapping("/lines/{id}")
    public TransitLine line(@PathVariable String id) {
        return service.line(id)
                .orElseThrow(() -> new ResponseStatusException(HttpStatus.NOT_FOUND, "Unknown line " + id));
    }
}

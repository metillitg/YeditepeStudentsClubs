package com.yeditepe.clubs.dto.response;

import com.yeditepe.clubs.domain.Event;

import java.time.Instant;

/** iOS {@code ClubEvent} ile birebir. */
public record EventResponse(String id,
                            String clubId,
                            String title,
                            String details,
                            String location,
                            Instant startDate,
                            Instant endDate,
                            Integer capacity,
                            Integer remainingCapacity) implements BaseResponse {

    /** @param remaining kotada kalan yer; kota yoksa {@code null} */
    public static EventResponse from(Event e, Integer remaining) {
        return new EventResponse(e.id(), e.clubId(), e.title(), BaseResponse.orEmpty(e.details()),
                e.location(), e.startDate(), e.endDate(), e.capacity(), remaining);
    }
}

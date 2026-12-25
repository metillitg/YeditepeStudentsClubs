package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.EventRequest;
import com.yeditepe.clubs.dto.response.BaseResponse;
import com.yeditepe.clubs.dto.response.EventResponse;
import com.yeditepe.clubs.security.CurrentUser;
import com.yeditepe.clubs.security.RequireRole;
import com.yeditepe.clubs.service.EventService;
import com.yeditepe.clubs.service.PlanService;
import jakarta.validation.Valid;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.PutMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;
import java.util.Map;

@RestController
@RequestMapping("/api/events")
public class EventController {
    private final EventService events;
    private final PlanService plans;

    public EventController(EventService events, PlanService plans) {
        this.events = events;
        this.plans = plans;
    }

    @GetMapping
    List<EventResponse> list(@CurrentUser User user) {
        List<Event> all = events.list();
        Map<String, Integer> remaining = plans.remainingCapacities(all);
        return BaseResponse.mapAll(all, e -> EventResponse.from(e, remaining.get(e.id())));
    }

    @RequireRole(UserRole.CLUB)
    @PostMapping
    @ResponseStatus(HttpStatus.CREATED)
    EventResponse create(@CurrentUser User actor, @Valid @RequestBody EventRequest request) {
        return response(events.create(actor, request));
    }

    @RequireRole(UserRole.CLUB)
    @PutMapping("/{eventId}")
    EventResponse update(@CurrentUser User actor, @PathVariable String eventId, @Valid @RequestBody EventRequest request) {
        return response(events.update(actor, eventId, request));
    }

    @RequireRole(UserRole.CLUB)
    @DeleteMapping("/{eventId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void delete(@CurrentUser User actor, @PathVariable String eventId) {
        events.delete(actor, eventId);
    }

    private EventResponse response(Event e) {
        return EventResponse.from(e, plans.remainingCapacities(List.of(e)).get(e.id()));
    }
}

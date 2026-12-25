package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.dto.request.EventRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.AttendanceRepository;
import com.yeditepe.clubs.repository.EventRepository;
import com.yeditepe.clubs.repository.RsvpRepository;
import com.yeditepe.clubs.util.Texts;
import org.springframework.stereotype.Service;

import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;

@Service
public class EventService {
    static final long MAX_DURATION_DAYS = 14;

    private final EventRepository events;
    private final RsvpRepository rsvps;
    private final AttendanceRepository attendance;
    private final AccessPolicy access;

    public EventService(EventRepository events, RsvpRepository rsvps, AttendanceRepository attendance, AccessPolicy access) {
        this.events = events;
        this.rsvps = rsvps;
        this.attendance = attendance;
        this.access = access;
    }

    /** Tüm etkinlikler; çakışma tespiti istemcide yapılır. */
    public List<Event> list() {
        return events.findAllByOrderByStartDateAsc();
    }

    public List<Event> listByClub(String clubId) {
        return events.findByClubId(clubId);
    }

    public Event require(String id) {
        return events.findById(id).orElseThrow(() -> ApiException.notFound(ErrorMessages.EVENT_NOT_FOUND));
    }

    /** {@code clubId} istemciden alınmaz; oturumdaki kulüp hesabının kulübü kullanılır. */
    public Event create(User actor, EventRequest request) {
        String clubId = access.requireClubAccount(actor);
        return events.save(build(null, clubId, request));
    }

    public Event update(User actor, String id, EventRequest request) {
        Event existing = require(id);
        access.requireClubOwner(actor, existing.clubId());
        return events.save(build(id, existing.clubId(), request));
    }

    /** Etkinlikle birlikte plan (RSVP) ve yoklama kayıtları da silinir. */
    public void delete(User actor, String id) {
        Event existing = require(id);
        access.requireClubOwner(actor, existing.clubId());
        events.deleteById(id);
        rsvps.deleteByEventId(id);
        attendance.deleteByEventId(id);
    }

    private Event build(String id, String clubId, EventRequest in) {
        Instant start = in.startDate().truncatedTo(ChronoUnit.MILLIS);   // Mongo milisaniye saklar
        Instant end = in.endDate().truncatedTo(ChronoUnit.MILLIS);
        if (!end.isAfter(start)) throw ApiException.badRequest(ErrorMessages.END_BEFORE_START);
        if (Duration.between(start, end).toDays() > MAX_DURATION_DAYS) {
            throw ApiException.badRequest(ErrorMessages.eventTooLong(MAX_DURATION_DAYS));
        }
        return new Event(id, clubId,
                Texts.strip(in.title()),
                Texts.strip(in.details()),
                Texts.strip(in.location()),
                start, end,
                in.capacity());
    }
}

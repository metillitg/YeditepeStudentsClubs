package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.Rsvp;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.RsvpRepository;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import java.util.HashMap;
import java.util.List;
import java.util.Map;

/** Öğrencinin "Katılacağım" planı. */
@Service
public class PlanService {
    private final RsvpRepository rsvps;
    private final EventService events;
    private final AccessPolicy access;

    public PlanService(RsvpRepository rsvps, EventService events, AccessPolicy access) {
        this.rsvps = rsvps;
        this.events = events;
        this.access = access;
    }

    public List<String> eventIds(User student) {
        return rsvps.findByUserId(student.id()).stream().map(Rsvp::eventId).toList();
    }

    /** Kulübün her etkinliği için "Katılacağım" sayısı (kimse yoksa 0). */
    public Map<String, Long> goingCounts(User actor, String clubId) {
        access.requireClubOwner(actor, clubId);
        return countByEvent(events.listByClub(clubId));
    }

    /** Kotası olan etkinliklerde kalan yer (en az 0). Kotasız etkinlikler sonuçta yer almaz. */
    public Map<String, Integer> remainingCapacities(List<Event> list) {
        List<Event> limited = list.stream().filter(e -> e.capacity() != null).toList();
        if (limited.isEmpty()) return Map.of();
        Map<String, Long> counts = countByEvent(limited);
        Map<String, Integer> remaining = new HashMap<>();
        limited.forEach(e -> remaining.put(e.id(), (int) Math.max(0, e.capacity() - counts.get(e.id()))));
        return remaining;
    }

    private Map<String, Long> countByEvent(List<Event> list) {
        Map<String, Long> counts = new HashMap<>();
        list.forEach(e -> counts.put(e.id(), 0L));
        rsvps.findByEventIdIn(counts.keySet()).forEach(r -> counts.merge(r.eventId(), 1L, Long::sum));
        return counts;
    }

    /**
     * Idempotent: zaten planda olan etkinliği tekrar eklemek veya olmayanı çıkarmak hata vermez.
     * Etkinliğin kotası doluysa ekleme 409 döner.
     */
    public void setGoing(User student, String eventId, boolean going) {
        Integer capacity = events.require(eventId).capacity();
        boolean exists = rsvps.existsByUserIdAndEventId(student.id(), eventId);
        if (going && !exists) {
            if (capacity != null && rsvps.countByEventId(eventId) >= capacity) throw ApiException.conflict(ErrorMessages.eventFull(capacity));
            Rsvp added;
            try {
                added = rsvps.save(new Rsvp(null, student.id(), eventId));
            } catch (DuplicateKeyException ignored) {
                return;   // Eşzamanlı istek zaten ekledi.
            }
            // Son yer için aynı anda gelen istekler ilk kontrolü birlikte geçebilir. Ekledikten sonra yeniden
            // sayıp fazlaysa geri almak, kotanın hiçbir durumda aşılmamasını sağlar.
            if (capacity != null && rsvps.countByEventId(eventId) > capacity) {
                rsvps.deleteById(added.id());
                throw ApiException.conflict(ErrorMessages.eventFull(capacity));
            }
        } else if (!going && exists) {
            rsvps.deleteByUserIdAndEventId(student.id(), eventId);
        }
    }
}

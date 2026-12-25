package com.yeditepe.clubs.service;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.Rsvp;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.RsvpRepository;
import org.junit.jupiter.api.Test;
import org.springframework.http.HttpStatus;

import java.util.List;
import java.util.Map;
import java.util.Set;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.mock;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

class PlanServiceTest {
    private final RsvpRepository rsvps = mock(RsvpRepository.class);
    private final EventService events = mock(EventService.class);
    private final PlanService service = new PlanService(rsvps, events, new AccessPolicy());

    @Test
    void countsGoingStudentsPerEventIncludingZero() {
        when(events.listByClub("c1")).thenReturn(List.of(
                TestData.event("e1", "c1", TestData.NOW, TestData.NOW.plusSeconds(60)),
                TestData.event("e2", "c1", TestData.NOW, TestData.NOW.plusSeconds(60))));
        when(rsvps.findByEventIdIn(Set.of("e1", "e2"))).thenReturn(List.of(new Rsvp("1", "a", "e1"), new Rsvp("2", "b", "e1")));
        assertEquals(Map.of("e1", 2L, "e2", 0L), service.goingCounts(TestData.club("c1"), "c1"));
    }

    private static Event event(String id, Integer capacity) {
        return new Event(id, "c1", "Etkinlik", "", "Amfi", TestData.NOW, TestData.NOW.plusSeconds(60), capacity);
    }

    @Test
    void remainingCapacityCoversOnlyLimitedEventsAndNeverGoesNegative() {
        when(rsvps.findByEventIdIn(Set.of("e1", "e2"))).thenReturn(List.of(
                new Rsvp("1", "a", "e1"), new Rsvp("2", "a", "e2"), new Rsvp("3", "b", "e2")));
        assertEquals(Map.of("e1", 2, "e2", 0),
                service.remainingCapacities(List.of(event("e1", 3), event("e2", 1), event("e3", null))));
    }

    private void eventWithCapacity(Integer capacity) {
        when(events.require("e1")).thenReturn(event("e1", capacity));
        when(rsvps.save(any())).thenReturn(new Rsvp("new", "uid-student", "e1"));
    }

    @Test
    void lastFreePlaceIsAccepted() {
        eventWithCapacity(50);
        when(rsvps.countByEventId("e1")).thenReturn(49L, 50L);
        service.setGoing(TestData.student(), "e1", true);
        verify(rsvps).save(any());
        verify(rsvps, never()).deleteById(any());
    }

    @Test
    void fiftyFirstStudentGetsFullError() {
        eventWithCapacity(50);
        when(rsvps.countByEventId("e1")).thenReturn(50L);
        ApiException e = assertThrows(ApiException.class, () -> service.setGoing(TestData.student(), "e1", true));
        assertEquals(HttpStatus.CONFLICT, e.status());
        assertEquals("Kota dolu: bu etkinlik en fazla 50 kişilik.", e.getMessage());
        verify(rsvps, never()).save(any());
    }

    @Test
    void simultaneousRequestOverCapacityIsRolledBack() {
        eventWithCapacity(50);
        when(rsvps.countByEventId("e1")).thenReturn(49L, 51L);
        assertThrows(ApiException.class, () -> service.setGoing(TestData.student(), "e1", true));
        verify(rsvps).deleteById("new");
    }

    @Test
    void studentAlreadyGoingIsNotRejectedAndCanLeaveFullEvent() {
        eventWithCapacity(1);
        when(rsvps.existsByUserIdAndEventId("uid-student", "e1")).thenReturn(true);
        when(rsvps.countByEventId("e1")).thenReturn(1L);
        service.setGoing(TestData.student(), "e1", true);
        service.setGoing(TestData.student(), "e1", false);
        verify(rsvps).deleteByUserIdAndEventId("uid-student", "e1");
    }

    @Test
    void eventWithoutCapacityIsUnlimited() {
        eventWithCapacity(null);
        when(rsvps.countByEventId("e1")).thenReturn(100_000L);
        service.setGoing(TestData.student(), "e1", true);
        verify(rsvps).save(any());
    }

    @Test
    void otherClubCannotSeeCounts() {
        assertThrows(ApiException.class, () -> service.goingCounts(TestData.club("c2"), "c1"));
    }
}

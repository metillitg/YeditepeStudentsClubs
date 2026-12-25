package com.yeditepe.clubs.service;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.dto.request.EventRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.AttendanceRepository;
import com.yeditepe.clubs.repository.EventRepository;
import com.yeditepe.clubs.repository.RsvpRepository;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.springframework.http.HttpStatus;

import java.time.Instant;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
class EventServiceTest {
    @Mock EventRepository events;
    @Mock RsvpRepository rsvps;
    @Mock AttendanceRepository attendance;

    private EventService service;
    private final Instant start = Instant.parse("2026-12-01T10:00:00.123456Z");

    @BeforeEach
    void setUp() {
        service = new EventService(events, rsvps, attendance, new AccessPolicy());
    }

    private EventRequest request(Instant s, Instant e) {
        return new EventRequest("  Başlık  ", null, " Amfi ", s, e, 50);
    }

    @Test
    void createNormalizesInputAndUsesActorsClub() {
        when(events.save(any())).thenAnswer(i -> i.getArgument(0));

        Event e = service.create(TestData.club("c1"), request(start, start.plusSeconds(3600)));

        assertEquals("c1", e.clubId());
        assertEquals("Başlık", e.title());
        assertEquals("", e.details());                       // null → "" (iOS String alanı null kabul etmez)
        assertEquals("Amfi", e.location());
        assertEquals(50, e.capacity());
        assertEquals(Instant.parse("2026-12-01T10:00:00.123Z"), e.startDate());   // milisaniyeye kırpılır
    }

    @Test
    void createRejectsEndNotAfterStart() {
        ApiException e = assertThrows(ApiException.class, () -> service.create(TestData.club("c1"), request(start, start)));
        assertEquals(HttpStatus.BAD_REQUEST, e.status());
        assertThrows(ApiException.class, () -> service.create(TestData.club("c1"), request(start, start.minusSeconds(60))));
        verify(events, never()).save(any());
    }

    @Test
    void createRejectsTooLongEvents() {
        assertThrows(ApiException.class,
                () -> service.create(TestData.club("c1"), request(start, start.plusSeconds((EventService.MAX_DURATION_DAYS + 1) * 86_400))));
    }

    @Test
    void studentCannotCreateEvents() {
        ApiException e = assertThrows(ApiException.class, () -> service.create(TestData.student(), request(start, start.plusSeconds(60))));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
    }

    @Test
    void clubCannotUpdateAnotherClubsEvent() {
        when(events.findById("e1")).thenReturn(Optional.of(TestData.event("e1", "c2", start, start.plusSeconds(3600))));
        ApiException e = assertThrows(ApiException.class, () -> service.update(TestData.club("c1"), "e1", request(start, start.plusSeconds(60))));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
        verify(events, never()).save(any());
    }

    @Test
    void updateKeepsOriginalClubAndId() {
        when(events.findById("e1")).thenReturn(Optional.of(TestData.event("e1", "c1", start, start.plusSeconds(3600))));
        when(events.save(any())).thenAnswer(i -> i.getArgument(0));

        Event updated = service.update(TestData.club("c1"), "e1", request(start, start.plusSeconds(7200)));

        assertEquals("e1", updated.id());
        assertEquals("c1", updated.clubId());
    }

    @Test
    void updateUnknownEventIs404() {
        when(events.findById("nope")).thenReturn(Optional.empty());
        ApiException e = assertThrows(ApiException.class, () -> service.update(TestData.club("c1"), "nope", request(start, start.plusSeconds(60))));
        assertEquals(HttpStatus.NOT_FOUND, e.status());
    }

    @Test
    void deleteAlsoRemovesPlansAndAttendance() {
        when(events.findById("e1")).thenReturn(Optional.of(TestData.event("e1", "c1", start, start.plusSeconds(3600))));

        service.delete(TestData.club("c1"), "e1");

        verify(events).deleteById("e1");
        verify(rsvps).deleteByEventId("e1");
        verify(attendance).deleteByEventId("e1");
    }

    @Test
    void deleteByOtherClubIsForbiddenAndDeletesNothing() {
        when(events.findById("e1")).thenReturn(Optional.of(TestData.event("e1", "c2", start, start.plusSeconds(3600))));
        assertThrows(ApiException.class, () -> service.delete(TestData.club("c1"), "e1"));
        verify(events, never()).deleteById(any());
        verify(rsvps, never()).deleteByEventId(any());
        verify(attendance, never()).deleteByEventId(any());
    }
}

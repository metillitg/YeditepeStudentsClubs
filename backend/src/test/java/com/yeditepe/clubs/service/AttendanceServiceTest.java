package com.yeditepe.clubs.service;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.config.AppProperties;
import com.yeditepe.clubs.domain.AttendanceRecord;
import com.yeditepe.clubs.domain.CheckInMethod;
import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.dto.request.CheckInRequest;
import com.yeditepe.clubs.dto.request.SelfCheckInRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.repository.AttendanceRepository;
import com.yeditepe.clubs.security.QrTokenService;
import org.junit.jupiter.api.BeforeEach;
import org.junit.jupiter.api.Test;
import org.junit.jupiter.api.extension.ExtendWith;
import org.mockito.Mock;
import org.mockito.junit.jupiter.MockitoExtension;
import org.mockito.junit.jupiter.MockitoSettings;
import org.mockito.quality.Strictness;
import org.springframework.http.HttpStatus;

import java.time.Instant;
import java.util.List;
import java.util.Optional;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertThrows;
import static org.mockito.ArgumentMatchers.any;
import static org.mockito.Mockito.never;
import static org.mockito.Mockito.verify;
import static org.mockito.Mockito.when;

@ExtendWith(MockitoExtension.class)
@MockitoSettings(strictness = Strictness.LENIENT)
class AttendanceServiceTest {
    @Mock AttendanceRepository attendance;
    @Mock EventService events;
    @Mock UserService users;

    private QrTokenService tokens;
    private AttendanceService service;

    private final User club = TestData.club("c1");
    private final User student = TestData.student();
    private final Instant eventStart = TestData.NOW.minusSeconds(600);
    private final Event event = TestData.event("e1", "c1", eventStart, eventStart.plusSeconds(7200));

    @BeforeEach
    void setUp() {
        tokens = new QrTokenService(new AppProperties("std.yeditepe.edu.tr", true, "secret", ""), TestData.clockAt(TestData.NOW));
        service = new AttendanceService(attendance, events, users, new AccessPolicy(), tokens, TestData.clockAt(TestData.NOW));
        when(events.require("e1")).thenReturn(event);
        when(attendance.existsByEventIdAndStudentNumber(any(), any())).thenReturn(false);
        when(attendance.save(any())).thenAnswer(i -> i.getArgument(0));
    }

    // ---- Kulüp yoklaması ----

    @Test
    void manualCheckInRejectsInvalidNumber() {
        for (String bad : new String[]{"", "abc", "1234567", "12345678901234567", "2021 0007"}) {
            ApiException e = assertThrows(ApiException.class, () -> service.checkIn(club, "e1", new CheckInRequest(bad, null)));
            assertEquals(HttpStatus.BAD_REQUEST, e.status(), bad);
        }
        verify(attendance, never()).save(any());
    }

    @Test
    void manualCheckInForUnregisteredStudentStoresEmptyName() {
        when(users.findByStudentNumber("20219999")).thenReturn(Optional.empty());
        AttendanceRecord r = service.checkIn(club, "e1", new CheckInRequest(" 20219999 ", null));
        assertEquals("20219999", r.studentNumber());
        assertEquals("", r.studentName());
        assertEquals(CheckInMethod.MANUAL, r.method());
        assertEquals(TestData.NOW, r.checkedInAt());
    }

    @Test
    void manualCheckInUsesRegisteredStudentsName() {
        when(users.findByStudentNumber("20210001")).thenReturn(Optional.of(student));
        assertEquals("Demo Öğrenci", service.checkIn(club, "e1", new CheckInRequest("20210001", null)).studentName());
    }

    @Test
    void qrCheckInResolvesStudentFromToken() {
        when(users.findStudentById("uid-student")).thenReturn(Optional.of(student));
        AttendanceRecord r = service.checkIn(club, "e1", new CheckInRequest(null, tokens.studentToken("uid-student")));
        assertEquals("20210001", r.studentNumber());
        assertEquals(CheckInMethod.STUDENT_QR, r.method());
    }

    @Test
    void qrCheckInRejectsForgedToken() {
        ApiException e = assertThrows(ApiException.class, () -> service.checkIn(club, "e1", new CheckInRequest(null, "uid-student.9999999999.forged")));
        assertEquals(HttpStatus.BAD_REQUEST, e.status());
    }

    @Test
    void duplicateCheckInIs409() {
        when(attendance.existsByEventIdAndStudentNumber("e1", "20210001")).thenReturn(true);
        ApiException e = assertThrows(ApiException.class, () -> service.checkIn(club, "e1", new CheckInRequest("20210001", null)));
        assertEquals(HttpStatus.CONFLICT, e.status());
    }

    @Test
    void otherClubCannotTakeAttendance() {
        ApiException e = assertThrows(ApiException.class, () -> service.checkIn(TestData.club("c2"), "e1", new CheckInRequest("20210001", null)));
        assertEquals(HttpStatus.FORBIDDEN, e.status());
        verify(attendance, never()).save(any());
    }

    // ---- Öğrenci yoklaması (etkinlik QR'ı) ----

    @Test
    void selfCheckInWithValidTokenDuringEventSucceeds() {
        AttendanceRecord r = service.selfCheckIn(student, "e1", new SelfCheckInRequest(tokens.eventToken("e1")));
        assertEquals(CheckInMethod.EVENT_QR, r.method());
        assertEquals("20210001", r.studentNumber());
    }

    @Test
    void selfCheckInRejectsInvalidToken() {
        ApiException e = assertThrows(ApiException.class, () -> service.selfCheckIn(student, "e1", new SelfCheckInRequest("1.bad")));
        assertEquals(HttpStatus.BAD_REQUEST, e.status());
        assertThrows(ApiException.class, () -> service.selfCheckIn(student, "e1", new SelfCheckInRequest(tokens.eventToken("other"))));
    }

    // ---- Yoklama yalnızca etkinlik saatlerinde ----

    private Event eventAt(long startOffsetSeconds, long endOffsetSeconds) {
        return TestData.event("e1", "c1", TestData.NOW.plusSeconds(startOffsetSeconds), TestData.NOW.plusSeconds(endOffsetSeconds));
    }

    private void assertNotOpen(String message, org.junit.jupiter.api.function.Executable action) {
        ApiException e = assertThrows(ApiException.class, action);
        assertEquals(HttpStatus.BAD_REQUEST, e.status());
        assertEquals(message, e.getMessage());
    }

    @Test
    void nothingIsAllowedBeforeTheEventStarts() {
        when(events.require("e1")).thenReturn(eventAt(60, 3600));
        String notStarted = com.yeditepe.clubs.exception.ErrorMessages.ATTENDANCE_NOT_STARTED;
        assertNotOpen(notStarted, () -> service.eventToken(club, "e1"));
        assertNotOpen(notStarted, () -> service.checkIn(club, "e1", new CheckInRequest("20210001", null)));
        assertNotOpen(notStarted, () -> service.selfCheckIn(student, "e1", new SelfCheckInRequest(tokens.eventToken("e1"))));
        verify(attendance, never()).save(any());
    }

    @Test
    void nothingIsAllowedAfterTheEventEnds() {
        when(events.require("e1")).thenReturn(eventAt(-3600, -1));
        String closed = com.yeditepe.clubs.exception.ErrorMessages.ATTENDANCE_CLOSED;
        assertNotOpen(closed, () -> service.eventToken(club, "e1"));
        assertNotOpen(closed, () -> service.checkIn(club, "e1", new CheckInRequest("20210001", null)));
        assertNotOpen(closed, () -> service.selfCheckIn(student, "e1", new SelfCheckInRequest(tokens.eventToken("e1"))));
        verify(attendance, never()).save(any());
    }

    @Test
    void everythingIsAllowedWhileTheEventIsRunning() {
        when(events.require("e1")).thenReturn(eventAt(-60, 3600));
        assertEquals(true, tokens.verifyEventToken("e1", service.eventToken(club, "e1")));
        assertEquals(CheckInMethod.MANUAL, service.checkIn(club, "e1", new CheckInRequest("20210001", null)).method());
        assertEquals(CheckInMethod.EVENT_QR, service.selfCheckIn(student, "e1", new SelfCheckInRequest(tokens.eventToken("e1"))).method());
    }

    @Test
    void theExactStartAndEndInstantsCountAsOpen() {
        when(events.require("e1")).thenReturn(eventAt(0, 3600));
        service.eventToken(club, "e1");
        when(events.require("e1")).thenReturn(eventAt(-3600, 0));
        service.eventToken(club, "e1");
    }

    @Test
    void viewingAndDeletingRecordsStaysPossibleAfterTheEvent() {
        when(events.require("e1")).thenReturn(eventAt(-7200, -3600));
        when(attendance.findByEventIdOrderByCheckedInAtDesc("e1")).thenReturn(List.of());
        assertEquals(List.of(), service.list(club, "e1"));
    }

    // ---- Kayıt silme ----

    private AttendanceRecord manual(String id, String eventId) {
        return new AttendanceRecord(id, eventId, null, "20219999", "", TestData.NOW, CheckInMethod.MANUAL);
    }

    @Test
    void ownerDeletesRecord() {
        when(attendance.findById("r1")).thenReturn(Optional.of(manual("r1", "e1")));
        service.delete(club, "e1", "r1");
        verify(attendance).deleteById("r1");
    }

    @Test
    void recordOfAnotherEventOrClubIsNotDeleted() {
        when(attendance.findById("r2")).thenReturn(Optional.of(manual("r2", "e2")));
        assertEquals(HttpStatus.NOT_FOUND, assertThrows(ApiException.class, () -> service.delete(club, "e1", "r2")).status());
        assertEquals(HttpStatus.FORBIDDEN, assertThrows(ApiException.class, () -> service.delete(TestData.club("c2"), "e1", "r1")).status());
        verify(attendance, never()).deleteById(any());
    }

    // ---- Kulübün listeleri ----

    @Test
    void onlyOwnerSeesAttendanceListAndEventCode() {
        assertThrows(ApiException.class, () -> service.list(TestData.club("c2"), "e1"));
        assertThrows(ApiException.class, () -> service.eventToken(TestData.club("c2"), "e1"));
        assertEquals(true, tokens.verifyEventToken("e1", service.eventToken(club, "e1")));
    }
}

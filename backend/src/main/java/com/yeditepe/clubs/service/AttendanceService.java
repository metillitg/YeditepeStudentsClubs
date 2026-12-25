package com.yeditepe.clubs.service;

import com.yeditepe.clubs.domain.AttendanceRecord;
import com.yeditepe.clubs.domain.CheckInMethod;
import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.dto.request.CheckInRequest;
import com.yeditepe.clubs.dto.request.SelfCheckInRequest;
import com.yeditepe.clubs.exception.ApiException;
import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.repository.AttendanceRepository;
import com.yeditepe.clubs.security.QrTokenService;
import com.yeditepe.clubs.util.StudentNumbers;
import com.yeditepe.clubs.util.Texts;
import org.springframework.dao.DuplicateKeyException;
import org.springframework.stereotype.Service;

import java.time.Clock;
import java.time.Duration;
import java.time.Instant;
import java.time.temporal.ChronoUnit;
import java.util.List;

/** Etkinlik yoklaması: kulüp öğrenci QR'ını tarar / numara girer, öğrenci etkinlik QR'ını tarar. */
@Service
public class AttendanceService {
    /**
     * Yoklamanın etkinlik saatlerinin dışında ne kadar önce/sonra açık kalacağı. Sıfır = yalnızca etkinlik sürerken.
     * Tüm yoklama yolları (QR gösterme, kulüp yoklaması, öğrenci öz-yoklaması) bu tek kuralı kullanır;
     * pay istenirse yalnızca burası değiştirilir. (iOS'taki {@code ClubEvent.attendanceMargin} ile aynı olmalı.)
     */
    static final Duration ATTENDANCE_MARGIN = Duration.ZERO;

    private final AttendanceRepository attendance;
    private final EventService events;
    private final UserService users;
    private final AccessPolicy access;
    private final QrTokenService tokens;
    private final Clock clock;

    public AttendanceService(AttendanceRepository attendance, EventService events, UserService users,
                             AccessPolicy access, QrTokenService tokens, Clock clock) {
        this.attendance = attendance;
        this.events = events;
        this.users = users;
        this.access = access;
        this.tokens = tokens;
        this.clock = clock;
    }

    public List<AttendanceRecord> list(User actor, String eventId) {
        access.requireClubOwner(actor, events.require(eventId).clubId());
        return attendance.findByEventIdOrderByCheckedInAtDesc(eventId);
    }

    /** Kulüp, öğrencilerin okutacağı kısa ömürlü etkinlik QR token'ını alır (istemci ~25 sn'de bir yeniler). */
    public String eventToken(User actor, String eventId) {
        Event event = events.require(eventId);
        access.requireClubOwner(actor, event.clubId());
        requireOpen(event);
        return tokens.eventToken(eventId);
    }

    /** Kulüp yoklama alır: öğrencinin QR token'ı veya elle girilen öğrenci numarası ile. */
    public AttendanceRecord checkIn(User actor, String eventId, CheckInRequest request) {
        Event event = events.require(eventId);
        access.requireClubOwner(actor, event.clubId());
        requireOpen(event);

        if (Texts.hasText(request.studentToken())) {
            String uid = tokens.verifyStudentToken(request.studentToken())
                    .orElseThrow(() -> ApiException.badRequest(ErrorMessages.INVALID_QR));
            User student = users.findStudentById(uid)
                    .orElseThrow(() -> ApiException.badRequest(ErrorMessages.STUDENT_NOT_FOUND));
            return record(eventId, student.id(), student.studentNumber(), student.fullName(), CheckInMethod.STUDENT_QR);
        }

        String number = Texts.strip(request.studentNumber());
        if (!StudentNumbers.isValid(number)) throw ApiException.badRequest(ErrorMessages.INVALID_STUDENT_NUMBER);
        // Uygulamaya kayıtlı olmayan öğrenciler de numarayla yoklamaya eklenebilir (adı boş kalır).
        String name = users.findByStudentNumber(number).map(User::fullName).orElse("");
        return record(eventId, null, number, name, CheckInMethod.MANUAL);
    }

    /** Hatalı yoklama kaydını siler. Kayıt bu etkinliğe ait olmalı. */
    public void delete(User actor, String eventId, String recordId) {
        access.requireClubOwner(actor, events.require(eventId).clubId());
        AttendanceRecord found = attendance.findById(recordId)
                .filter(r -> r.eventId().equals(eventId))
                .orElseThrow(() -> ApiException.notFound(ErrorMessages.ATTENDANCE_NOT_FOUND));
        attendance.deleteById(found.id());
    }

    /** Öğrenci, kulübün gösterdiği etkinlik QR'ını okutarak kendi yoklamasını verir. */
    public AttendanceRecord selfCheckIn(User student, String eventId, SelfCheckInRequest request) {
        Event event = events.require(eventId);
        if (!tokens.verifyEventToken(eventId, request.token())) throw ApiException.badRequest(ErrorMessages.INVALID_QR);

        requireOpen(event);
        return record(eventId, student.id(), student.studentNumber(), student.fullName(), CheckInMethod.EVENT_QR);
    }

    /** Yoklama yalnızca etkinlik saatlerinde ({@link #ATTENDANCE_MARGIN} payıyla) alınabilir. */
    private void requireOpen(Event event) {
        Instant now = clock.instant();
        if (now.isBefore(event.startDate().minus(ATTENDANCE_MARGIN))) throw ApiException.badRequest(ErrorMessages.ATTENDANCE_NOT_STARTED);
        if (now.isAfter(event.endDate().plus(ATTENDANCE_MARGIN))) throw ApiException.badRequest(ErrorMessages.ATTENDANCE_CLOSED);
    }

    private AttendanceRecord record(String eventId, String userId, String number, String name, CheckInMethod method) {
        if (attendance.existsByEventIdAndStudentNumber(eventId, number)) throw ApiException.conflict(ErrorMessages.ALREADY_CHECKED_IN);
        try {
            return attendance.save(new AttendanceRecord(null, eventId, userId, number, name,
                    clock.instant().truncatedTo(ChronoUnit.MILLIS), method));
        } catch (DuplicateKeyException e) {
            throw ApiException.conflict(ErrorMessages.ALREADY_CHECKED_IN);
        }
    }
}

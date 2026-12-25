package com.yeditepe.clubs.controller;

import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;
import com.yeditepe.clubs.dto.request.CheckInRequest;
import com.yeditepe.clubs.dto.request.SelfCheckInRequest;
import com.yeditepe.clubs.dto.response.AttendanceResponse;
import com.yeditepe.clubs.dto.response.BaseResponse;
import com.yeditepe.clubs.dto.response.TokenResponse;
import com.yeditepe.clubs.security.CurrentUser;
import com.yeditepe.clubs.security.RequireRole;
import com.yeditepe.clubs.service.AttendanceService;
import org.springframework.http.HttpStatus;
import org.springframework.web.bind.annotation.DeleteMapping;
import org.springframework.web.bind.annotation.GetMapping;
import org.springframework.web.bind.annotation.PathVariable;
import org.springframework.web.bind.annotation.PostMapping;
import org.springframework.web.bind.annotation.RequestBody;
import org.springframework.web.bind.annotation.RequestMapping;
import org.springframework.web.bind.annotation.ResponseStatus;
import org.springframework.web.bind.annotation.RestController;

import java.util.List;

/** Etkinlik yoklaması (QR ile veya manuel). */
@RestController
@RequestMapping("/api/events/{eventId}")
public class AttendanceController {
    private final AttendanceService attendance;

    public AttendanceController(AttendanceService attendance) {
        this.attendance = attendance;
    }

    @RequireRole(UserRole.CLUB)
    @GetMapping("/attendance")
    List<AttendanceResponse> list(@CurrentUser User actor, @PathVariable String eventId) {
        return BaseResponse.mapAll(attendance.list(actor, eventId), AttendanceResponse::from);
    }

    /** Hatalı kaydı siler (ör. yanlış girilen numara). */
    @RequireRole(UserRole.CLUB)
    @DeleteMapping("/attendance/{recordId}")
    @ResponseStatus(HttpStatus.NO_CONTENT)
    void delete(@CurrentUser User actor, @PathVariable String eventId, @PathVariable String recordId) {
        attendance.delete(actor, eventId, recordId);
    }

    /** Kulübün ekranda göstereceği, öğrencilerin okutacağı etkinlik QR token'ı. */
    @RequireRole(UserRole.CLUB)
    @GetMapping("/checkin-code")
    TokenResponse checkInCode(@CurrentUser User actor, @PathVariable String eventId) {
        return new TokenResponse(attendance.eventToken(actor, eventId));
    }

    /** Kulüp yoklaması: öğrenci QR token'ı veya elle numara. */
    @RequireRole(UserRole.CLUB)
    @PostMapping("/checkin")
    @ResponseStatus(HttpStatus.CREATED)
    AttendanceResponse checkIn(@CurrentUser User actor, @PathVariable String eventId, @RequestBody CheckInRequest request) {
        return AttendanceResponse.from(attendance.checkIn(actor, eventId, request));
    }

    /** Öğrenci yoklaması: etkinlik QR'ını okutur. */
    @RequireRole(UserRole.STUDENT)
    @PostMapping("/self-checkin")
    @ResponseStatus(HttpStatus.CREATED)
    AttendanceResponse selfCheckIn(@CurrentUser User student, @PathVariable String eventId, @RequestBody SelfCheckInRequest request) {
        return AttendanceResponse.from(attendance.selfCheckIn(student, eventId, request));
    }
}

package com.yeditepe.clubs.dto.response;

import com.yeditepe.clubs.domain.AttendanceRecord;
import com.yeditepe.clubs.domain.CheckInMethod;

import java.time.Instant;

/** iOS {@code AttendanceRecord} ile birebir. */
public record AttendanceResponse(String id,
                                 String eventId,
                                 String studentNumber,
                                 String studentName,
                                 Instant checkedInAt,
                                 CheckInMethod method) implements BaseResponse {

    public static AttendanceResponse from(AttendanceRecord r) {
        return new AttendanceResponse(r.id(), r.eventId(), r.studentNumber(),
                BaseResponse.orEmpty(r.studentName()), r.checkedInAt(), r.method());
    }
}

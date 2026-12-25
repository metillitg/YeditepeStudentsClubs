package com.yeditepe.clubs.domain;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

/**
 * Bir etkinliğe katılan öğrencinin yoklama kaydı (öğrenci başına etkinlik başına bir tane).
 * {@code userId} yalnızca QR ile alınan yoklamada doludur; elle girilen numara bir hesaba bağlanmaz ({@code null}).
 */
@Document("attendance")
@CompoundIndex(name = "event_student", def = "{'eventId': 1, 'studentNumber': 1}", unique = true)
public record AttendanceRecord(@Id String id,
                               String eventId,
                               @Indexed String userId,
                               String studentNumber,
                               String studentName,
                               Instant checkedInAt,
                               CheckInMethod method) {}

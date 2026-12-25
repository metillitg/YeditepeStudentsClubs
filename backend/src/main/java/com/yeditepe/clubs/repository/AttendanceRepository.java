package com.yeditepe.clubs.repository;

import com.yeditepe.clubs.domain.AttendanceRecord;
import com.yeditepe.clubs.domain.CheckInMethod;
import org.springframework.data.mongodb.repository.MongoRepository;

import java.util.List;

public interface AttendanceRepository extends MongoRepository<AttendanceRecord, String> {
    List<AttendanceRecord> findByEventIdOrderByCheckedInAtDesc(String eventId);

    boolean existsByEventIdAndStudentNumber(String eventId, String studentNumber);

    List<AttendanceRecord> findByUserId(String userId);

    List<AttendanceRecord> findByStudentNumberAndMethod(String studentNumber, CheckInMethod method);

    void deleteByEventId(String eventId);

    void deleteByUserId(String userId);
}

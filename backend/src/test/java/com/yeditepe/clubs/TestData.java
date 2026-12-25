package com.yeditepe.clubs;

import com.yeditepe.clubs.domain.Event;
import com.yeditepe.clubs.domain.User;
import com.yeditepe.clubs.domain.UserRole;

import java.time.Clock;
import java.time.Instant;
import java.time.ZoneOffset;

/** Testlerde ortak kullanılan örnek veriler. */
public final class TestData {
    public static final Instant NOW = Instant.parse("2026-12-01T12:00:00Z");

    private TestData() {}

    public static Clock clockAt(Instant instant) { return Clock.fixed(instant, ZoneOffset.UTC); }

    public static User student() {
        return new User("uid-student", UserRole.STUDENT, "Demo Öğrenci", "20210001@std.yeditepe.edu.tr", "20210001", "Bilgisayar", null);
    }

    public static User club(String clubId) {
        return new User("uid-" + clubId, UserRole.CLUB, "Kulüp " + clubId, clubId + "@kulup.example", null, null, clubId);
    }

    public static Event event(String id, String clubId, Instant start, Instant end) {
        return new Event(id, clubId, "Etkinlik", "", "Amfi", start, end, null);
    }
}

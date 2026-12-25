package com.yeditepe.clubs.security;

import com.yeditepe.clubs.TestData;
import com.yeditepe.clubs.config.AppProperties;
import org.junit.jupiter.api.Test;

import java.time.Instant;

import static org.junit.jupiter.api.Assertions.assertEquals;
import static org.junit.jupiter.api.Assertions.assertFalse;
import static org.junit.jupiter.api.Assertions.assertTrue;

class QrTokenServiceTest {
    private static QrTokenService service(String secret, Instant now) {
        return new QrTokenService(new AppProperties("std.yeditepe.edu.tr", true, secret, ""), TestData.clockAt(now));
    }

    private final QrTokenService tokens = service("test-secret", TestData.NOW);

    @Test
    void studentTokenRoundTrip() {
        assertEquals("uid123", tokens.verifyStudentToken(tokens.studentToken("uid123")).orElseThrow());
    }

    @Test
    void studentTokenWithDotsInUidStillParses() {
        assertEquals("a.b.c", tokens.verifyStudentToken(tokens.studentToken("a.b.c")).orElseThrow());
    }

    @Test
    void tamperedStudentTokenIsRejected() {
        String token = tokens.studentToken("uid123");
        assertTrue(tokens.verifyStudentToken(token.replace("uid123", "uid999")).isEmpty());
        assertTrue(tokens.verifyStudentToken(token + "x").isEmpty());
        assertTrue(tokens.verifyStudentToken("garbage").isEmpty());
        assertTrue(tokens.verifyStudentToken(null).isEmpty());
    }

    @Test
    void tokenSignedWithOtherSecretIsRejected() {
        QrTokenService other = service("other-secret", TestData.NOW);
        assertTrue(tokens.verifyStudentToken(other.studentToken("uid123")).isEmpty());
    }

    @Test
    void studentTokenExpiresAfterSixtySeconds() {
        String token = tokens.studentToken("uid123");
        assertTrue(service("test-secret", TestData.NOW.plusSeconds(59)).verifyStudentToken(token).isPresent());
        assertTrue(service("test-secret", TestData.NOW.plusSeconds(61)).verifyStudentToken(token).isEmpty());
    }

    @Test
    void eventTokenIsBoundToEvent() {
        String token = tokens.eventToken("event1");
        assertTrue(tokens.verifyEventToken("event1", token));
        assertFalse(tokens.verifyEventToken("event2", token));
        assertFalse(tokens.verifyEventToken("event1", "1.abc"));
        assertFalse(tokens.verifyEventToken("event1", null));
    }

    @Test
    void eventTokenIsAcceptedForOneWindowThenExpires() {
        String token = tokens.eventToken("event1");
        assertTrue(service("test-secret", TestData.NOW.plusSeconds(30)).verifyEventToken("event1", token), "bir sonraki pencere hâlâ geçerli");
        assertFalse(service("test-secret", TestData.NOW.plusSeconds(90)).verifyEventToken("event1", token), "iki pencere sonra geçersiz");
    }
}

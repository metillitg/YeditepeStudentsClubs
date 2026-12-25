package com.yeditepe.clubs.security;

import com.yeditepe.clubs.config.AppProperties;
import org.slf4j.Logger;
import org.slf4j.LoggerFactory;
import org.springframework.stereotype.Service;

import javax.crypto.Mac;
import javax.crypto.spec.SecretKeySpec;
import java.nio.charset.StandardCharsets;
import java.security.MessageDigest;
import java.security.SecureRandom;
import java.time.Clock;
import java.util.Base64;
import java.util.Optional;

/**
 * Kısa ömürlü, HMAC-SHA256 ile imzalı QR token'ları.
 * <ul>
 *   <li>Öğrenci token'ı: {@code {uid}.{bitişUnixSn}.{imza}} (60 sn geçerli) — kulüp öğrencinin QR'ını okutur.</li>
 *   <li>Etkinlik token'ı: {@code {30snPenceresi}.{imza}} (~60 sn geçerli) — öğrenci etkinlik QR'ını okutur.</li>
 * </ul>
 * Ekran görüntüsü paylaşılsa bile kod hızla geçersiz olur.
 */
@Service
public class QrTokenService {
    private static final Logger log = LoggerFactory.getLogger(QrTokenService.class);
    private static final long STUDENT_TTL_SECONDS = 60;
    private static final long EVENT_WINDOW_SECONDS = 30;

    private final byte[] secret;
    private final Clock clock;

    public QrTokenService(AppProperties props, Clock clock) {
        this.clock = clock;
        String configured = props.tokenSecret();
        if (configured == null || configured.isBlank()) {
            byte[] random = new byte[32];
            new SecureRandom().nextBytes(random);
            this.secret = random;
            log.warn("TOKEN_SECRET tanımlı değil; rastgele bir anahtar üretildi. Birden fazla sunucu çalıştırıyorsanız TOKEN_SECRET ayarlayın.");
        } else {
            this.secret = configured.getBytes(StandardCharsets.UTF_8);
        }
    }

    // ---- Öğrenci ----

    public String studentToken(String uid) {
        String payload = uid + "." + (clock.instant().getEpochSecond() + STUDENT_TTL_SECONDS);
        return payload + "." + sign("student:" + payload);
    }

    /** Geçerliyse uid döner. */
    public Optional<String> verifyStudentToken(String token) {
        if (token == null) return Optional.empty();
        int last = token.lastIndexOf('.');
        int prev = last > 0 ? token.lastIndexOf('.', last - 1) : -1;
        if (last < 0 || prev <= 0) return Optional.empty();
        String payload = token.substring(0, last);
        String signature = token.substring(last + 1);
        if (!constantTimeEquals(sign("student:" + payload), signature)) return Optional.empty();
        try {
            long exp = Long.parseLong(token.substring(prev + 1, last));
            if (clock.instant().getEpochSecond() > exp) return Optional.empty();
        } catch (NumberFormatException e) {
            return Optional.empty();
        }
        return Optional.of(token.substring(0, prev));
    }

    // ---- Etkinlik ----

    public String eventToken(String eventId) {
        return eventToken(eventId, currentWindow());
    }

    public boolean verifyEventToken(String eventId, String token) {
        if (token == null) return false;
        long now = currentWindow();
        // Mevcut ve bir önceki pencere kabul edilir (ekran yenileme gecikmesi için).
        return constantTimeEquals(eventToken(eventId, now), token) || constantTimeEquals(eventToken(eventId, now - 1), token);
    }

    private String eventToken(String eventId, long window) {
        return window + "." + sign("event:" + eventId + ":" + window);
    }

    private long currentWindow() {
        return clock.instant().getEpochSecond() / EVENT_WINDOW_SECONDS;
    }

    // ---- İmza ----

    private String sign(String data) {
        try {
            Mac mac = Mac.getInstance("HmacSHA256");
            mac.init(new SecretKeySpec(secret, "HmacSHA256"));
            return Base64.getUrlEncoder().withoutPadding().encodeToString(mac.doFinal(data.getBytes(StandardCharsets.UTF_8)));
        } catch (Exception e) {
            throw new IllegalStateException(e);
        }
    }

    private static boolean constantTimeEquals(String a, String b) {
        return MessageDigest.isEqual(a.getBytes(StandardCharsets.UTF_8), b.getBytes(StandardCharsets.UTF_8));
    }
}

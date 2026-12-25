package com.yeditepe.clubs.domain;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;

/**
 * Bir organizatörün (kulüp, bölüm vb.) düzenlediği etkinlik.
 * {@code capacity}: planına ekleyebilecek en fazla öğrenci sayısı; {@code null} = sınırsız.
 */
@Document("events")
public record Event(@Id String id,
                    @Indexed String clubId,
                    String title,
                    String details,
                    String location,
                    @Indexed Instant startDate,
                    Instant endDate,
                    Integer capacity) {}

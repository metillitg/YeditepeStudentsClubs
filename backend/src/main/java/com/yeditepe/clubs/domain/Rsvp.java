package com.yeditepe.clubs.domain;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

/** Öğrencinin "Katılacağım" planındaki bir etkinlik. */
@Document("rsvps")
@CompoundIndex(name = "user_event", def = "{'userId': 1, 'eventId': 1}", unique = true)
public record Rsvp(@Id String id, String userId, @Indexed String eventId) {}

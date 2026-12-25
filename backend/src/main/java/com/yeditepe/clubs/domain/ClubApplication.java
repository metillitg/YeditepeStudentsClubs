package com.yeditepe.clubs.domain;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.index.CompoundIndex;
import org.springframework.data.mongodb.core.index.Indexed;
import org.springframework.data.mongodb.core.mapping.Document;

import java.time.Instant;
import java.util.List;

/** Öğrencinin bir kulübe uygulama içi formla yaptığı başvuru (öğrenci başına kulüp başına bir tane). */
@Document("applications")
@CompoundIndex(name = "club_user", def = "{'clubId': 1, 'userId': 1}", unique = true)
public record ClubApplication(@Id String id,
                              String clubId,
                              @Indexed String userId,
                              String studentNumber,
                              String studentName,
                              List<Answer> answers,
                              Instant submittedAt) {}

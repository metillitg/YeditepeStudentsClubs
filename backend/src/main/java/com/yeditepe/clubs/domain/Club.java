package com.yeditepe.clubs.domain;

import org.springframework.data.annotation.Id;
import org.springframework.data.mongodb.core.mapping.Document;

/** Kulüp / organizatör sayfası. */
@Document("clubs")
public record Club(@Id String id,
                   String name,
                   OrganizerKind kind,
                   String category,
                   String tagline,
                   String about,
                   String colorHex,
                   String symbol,
                   String instagram,
                   String contactEmail,
                   JoinForm joinForm) {}

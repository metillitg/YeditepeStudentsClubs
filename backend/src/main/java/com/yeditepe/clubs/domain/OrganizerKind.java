package com.yeditepe.clubs.domain;

import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Organizatör türü. Mekanizmalar (takvim, çakışma, yoklama) yalnızca öğrenci kulüplerine bağlı değildir;
 * bölüm veya üniversite birimleri de aynı yapıyla etkinlik açabilir.
 */
public enum OrganizerKind {
    CLUB("club"),
    DEPARTMENT("department"),
    UNIVERSITY("university"),
    OTHER("other");

    private final String wire;

    OrganizerKind(String wire) { this.wire = wire; }

    @JsonValue
    public String wire() { return wire; }
}

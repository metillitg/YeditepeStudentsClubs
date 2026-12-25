package com.yeditepe.clubs.domain;

import com.fasterxml.jackson.annotation.JsonValue;

/** Yoklamanın nasıl alındığı. */
public enum CheckInMethod {
    /** Kulüp, öğrencinin kişisel QR'ını taradı. */
    STUDENT_QR("studentQR"),
    /** Öğrenci, kulübün gösterdiği etkinlik QR'ını taradı. */
    EVENT_QR("eventQR"),
    /** Öğrenci numarası elle girildi. */
    MANUAL("manual");

    private final String wire;

    CheckInMethod(String wire) { this.wire = wire; }

    @JsonValue
    public String wire() { return wire; }
}

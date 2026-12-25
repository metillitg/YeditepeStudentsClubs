package com.yeditepe.clubs.domain;

import com.fasterxml.jackson.annotation.JsonValue;

/**
 * Kullanıcı rolü. {@code CLUB} = kulüp / organizatör hesabı.
 * JSON değerleri iOS uygulamasındaki {@code UserRole} raw değerleriyle birebir aynıdır.
 */
public enum UserRole {
    STUDENT("student"),
    CLUB("club");

    private final String wire;

    UserRole(String wire) { this.wire = wire; }

    @JsonValue
    public String wire() { return wire; }
}

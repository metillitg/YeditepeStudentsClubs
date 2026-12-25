package com.yeditepe.clubs.domain;

import com.fasterxml.jackson.annotation.JsonValue;

/** Kaydolma formunun biçimi: yok, dış bağlantı veya uygulama içi form. */
public enum JoinFormMode {
    NONE("none"),
    LINK("link"),
    BUILT_IN("builtIn");

    private final String wire;

    JoinFormMode(String wire) { this.wire = wire; }

    @JsonValue
    public String wire() { return wire; }
}

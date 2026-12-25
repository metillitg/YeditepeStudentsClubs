package com.yeditepe.clubs.util;

/** Metin normalleştirme yardımcıları. */
public final class Texts {
    private Texts() {}

    /** null → "", baştaki/sondaki boşluklar kırpılır. (iOS String alanları null kabul etmez.) */
    public static String strip(String s) {
        return s == null ? "" : s.strip();
    }

    public static boolean hasText(String s) {
        return s != null && !s.isBlank();
    }
}

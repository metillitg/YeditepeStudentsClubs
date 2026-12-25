package com.yeditepe.clubs.util;

import java.util.regex.Pattern;

/** Öğrenci numarası biçimi (iOS tarafındaki {@code StudentNumber} ile aynı: 8–16 rakam). */
public final class StudentNumbers {
    /** Tek doğruluk kaynağı: hem bu sınıf hem DTO doğrulaması (@Pattern) bunu kullanır. */
    public static final int MIN_LENGTH = 8;
    public static final int MAX_LENGTH = 16;
    public static final String REGEX = "^\\d{" + MIN_LENGTH + "," + MAX_LENGTH + "}$";
    private static final Pattern PATTERN = Pattern.compile(REGEX);

    private StudentNumbers() {}

    public static boolean isValid(String number) {
        return number != null && PATTERN.matcher(number).matches();
    }
}

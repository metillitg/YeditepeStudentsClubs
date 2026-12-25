package com.yeditepe.clubs.dto.request;

/** Kulüp yoklaması: öğrencinin QR token'ı ({@code studentToken}) veya elle numara ({@code studentNumber}). */
public record CheckInRequest(String studentNumber, String studentToken) {}

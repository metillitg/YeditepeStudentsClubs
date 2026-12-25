package com.yeditepe.clubs.security;

/** Doğrulanmış Firebase ID token'ından çıkarılan kimlik. */
public record AuthUser(String uid, String email, boolean emailVerified) {}

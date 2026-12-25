package com.yeditepe.clubs.domain;

/** Başvuru formundaki bir sorunun cevabı. Etiket sunucudaki form tanımından alınır. */
public record Answer(String fieldId, String label, String value) {}

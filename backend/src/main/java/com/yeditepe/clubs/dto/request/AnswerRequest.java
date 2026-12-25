package com.yeditepe.clubs.dto.request;

import jakarta.validation.constraints.Size;

/** Tek sorunun cevabı. {@code fieldId} formdaki sorunun kimliğidir; soru metni istemciden alınmaz. */
public record AnswerRequest(
        String fieldId,

        @Size(max = 2000, message = "Cevaplar en fazla 2000 karakter olabilir.")
        String value) {}

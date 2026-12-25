package com.yeditepe.clubs.dto.request;

import jakarta.validation.constraints.Max;
import jakarta.validation.constraints.Min;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Size;

import java.time.Instant;

/** Etkinlik oluşturma/güncelleme. {@code id} ve {@code clubId} gönderilse de yok sayılır. */
public record EventRequest(
        @NotBlank(message = "Başlık gerekli.")
        @Size(max = 120, message = "Başlık en fazla 120 karakter olabilir.")
        String title,

        @Size(max = 4000, message = "Açıklama en fazla 4000 karakter olabilir.")
        String details,

        @NotBlank(message = "Mekân gerekli.")
        @Size(max = 120, message = "Mekân en fazla 120 karakter olabilir.")
        String location,

        @NotNull(message = "Başlangıç zamanı gerekli.") Instant startDate,
        @NotNull(message = "Bitiş zamanı gerekli.") Instant endDate,

        /** Boşsa kota yok. */
        @Min(value = 1, message = "Kota en az 1 kişi olmalı.")
        @Max(value = 100_000, message = "Kota en fazla 100000 kişi olabilir.")
        Integer capacity) {}

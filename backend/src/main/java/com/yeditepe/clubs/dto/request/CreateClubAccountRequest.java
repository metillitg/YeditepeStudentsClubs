package com.yeditepe.clubs.dto.request;

import com.yeditepe.clubs.domain.OrganizerKind;
import jakarta.validation.constraints.Email;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Size;

/** Yönetici tarafından kulüp / organizatör hesabı açma. */
public record CreateClubAccountRequest(
        @NotBlank(message = "E-posta gerekli.")
        @Email(message = "Geçersiz e-posta.")
        @Size(max = 120, message = "E-posta en fazla 120 karakter olabilir.")
        String email,

        @NotBlank(message = "Şifre gerekli.")
        @Size(min = 8, max = 100, message = "Şifre en az 8 karakter olmalı.")
        String password,

        @NotBlank(message = "Kulüp adı gerekli.")
        @Size(max = 80, message = "Kulüp adı en fazla 80 karakter olabilir.")
        String name,

        /** Boşsa {@code club}. */
        OrganizerKind kind,

        @Size(max = 40, message = "Kategori en fazla 40 karakter olabilir.")
        String category) {}

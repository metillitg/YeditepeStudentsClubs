package com.yeditepe.clubs.dto.request;

import com.yeditepe.clubs.domain.OrganizerKind;
import jakarta.validation.Valid;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.NotNull;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/** Kulüp sayfası güncelleme. {@code id} gövdeden değil yoldan alınır. */
public record UpdateClubRequest(
        @NotBlank(message = "Kulüp adı gerekli.")
        @Size(max = 80, message = "Kulüp adı en fazla 80 karakter olabilir.")
        String name,

        @NotNull(message = "Organizatör türü gerekli.") OrganizerKind kind,

        @Size(max = 40, message = "Kategori en fazla 40 karakter olabilir.")
        String category,

        @Size(max = 120, message = "Slogan en fazla 120 karakter olabilir.")
        String tagline,

        @Size(max = 4000, message = "Hakkında en fazla 4000 karakter olabilir.")
        String about,

        @NotNull(message = "Renk gerekli.")
        @Pattern(regexp = "^#[0-9A-Fa-f]{6}$", message = "Geçersiz renk.")
        String colorHex,

        @NotNull(message = "Simge gerekli.")
        @Pattern(regexp = "^[A-Za-z0-9.]{1,60}$", message = "Geçersiz simge.")
        String symbol,

        @Pattern(regexp = "^@*[A-Za-z0-9._]{0,60}$", message = "Geçersiz Instagram kullanıcı adı.")
        String instagram,

        @Size(max = 120, message = "İletişim e-postası en fazla 120 karakter olabilir.")
        @Pattern(regexp = "^$|^[^@\\s]+@[^@\\s]+$", message = "Geçersiz iletişim e-postası.")
        String contactEmail,

        @Valid JoinFormRequest joinForm) {}

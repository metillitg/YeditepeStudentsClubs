package com.yeditepe.clubs.dto.request;

import com.yeditepe.clubs.exception.ErrorMessages;
import com.yeditepe.clubs.util.StudentNumbers;
import jakarta.validation.constraints.NotBlank;
import jakarta.validation.constraints.Pattern;
import jakarta.validation.constraints.Size;

/**
 * Öğrenci profili: hem kayıtta hem profil düzenlemede kullanılır.
 * Öğrenci e-postası (isim.soyisim@std...) numarayı içermediği için numara istemciden alınır.
 * E-posta ise istemciden değil, doğrulanmış Firebase token'ından okunur.
 */
public record RegisterStudentRequest(
        @NotBlank(message = "Öğrenci numarası gerekli.")
        @Pattern(regexp = StudentNumbers.REGEX, message = ErrorMessages.INVALID_STUDENT_NUMBER)
        String studentNumber,

        @NotBlank(message = "Ad Soyad gerekli.")
        @Size(max = 100, message = "Ad Soyad en fazla 100 karakter olabilir.")
        String fullName,

        @Size(max = 100, message = "Bölüm en fazla 100 karakter olabilir.")
        String department) {}

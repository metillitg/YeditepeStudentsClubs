package com.yeditepe.clubs.exception;

import com.yeditepe.clubs.util.StudentNumbers;

/** Kullanıcıya dönen tüm hata metinleri tek yerde (aynı mesaj birden çok yerde geçmesin diye). */
public final class ErrorMessages {
    private ErrorMessages() {}

    // Oturum / yetki
    public static final String SESSION_REQUIRED = "Oturum gerekli.";
    public static final String SESSION_INVALID = "Oturum geçersiz veya süresi dolmuş.";
    public static final String FORBIDDEN = "Bu işlem için yetkiniz yok.";
    public static final String STUDENT_ONLY = "Bu işlem yalnızca öğrenciler içindir.";
    public static final String EMAIL_NOT_VERIFIED = "E-posta adresiniz henüz doğrulanmamış.";
    public static final String ADMIN_KEY_INVALID = "Geçersiz yönetici anahtarı.";
    public static final String NOT_FOUND = "Bulunamadı.";

    // Kayıt
    public static final String SCHOOL_EMAIL_ONLY = "Yalnızca okul öğrenci e-postası ile kayıt olunabilir.";
    public static final String INVALID_STUDENT_NUMBER = "Geçerli bir öğrenci numarası girin (" + StudentNumbers.MIN_LENGTH + "–" + StudentNumbers.MAX_LENGTH + " rakam).";
    public static final String STUDENT_NUMBER_TAKEN = "Bu öğrenci numarası ile zaten bir hesap var.";

    // Kaynaklar
    public static final String PROFILE_NOT_FOUND = "Profil bulunamadı.";
    public static final String CLUB_NOT_FOUND = "Kulüp bulunamadı.";
    public static final String EVENT_NOT_FOUND = "Etkinlik bulunamadı.";
    public static final String STUDENT_NOT_FOUND = "Öğrenci bulunamadı.";

    public static final String ATTENDANCE_NOT_FOUND = "Yoklama kaydı bulunamadı.";
    public static final String APPLICATION_NOT_FOUND = "Başvuru bulunamadı.";

    // Hesap silme
    public static final String CLUB_ACCOUNT_DELETE = "Kulüp hesaplarını yalnızca yönetici silebilir.";
    public static final String ACCOUNT_DELETE_FAILED = "Hesap tamamen silinemedi. Lütfen tekrar deneyin.";

    // Etkinlik
    public static final String END_BEFORE_START = "Bitiş saati başlangıçtan sonra olmalı.";
    public static String eventTooLong(long maxDays) { return "Etkinlik en fazla " + maxDays + " gün sürebilir."; }
    public static String eventFull(int capacity) { return "Kota dolu: bu etkinlik en fazla " + capacity + " kişilik."; }

    // Yoklama / QR
    public static final String INVALID_QR = "Geçersiz veya süresi dolmuş QR kod.";
    public static final String ALREADY_CHECKED_IN = "Bu öğrenci zaten yoklamada kayıtlı.";
    public static final String ATTENDANCE_NOT_STARTED = "Yoklama, etkinlik başladığında açılır.";
    public static final String ATTENDANCE_CLOSED = "Etkinlik sona erdi; yoklama kapandı.";

    // Kaydolma formu / başvuru
    public static final String CLUB_NOT_ACCEPTING_APPLICATIONS = "Bu kulüp uygulama içi başvuru almıyor.";
    public static String requiredQuestionBlank(String label) { return "Zorunlu soru boş bırakılamaz: " + label; }
    public static String builtInFormSize(int max) { return "Uygulama içi form en fazla " + max + " soru içerebilir."; }
    public static final String INVALID_FORM_LINK = "Form bağlantısı http:// veya https:// ile başlayan geçerli bir adres olmalı.";

    // Yönetici
    public static String firebaseAccountFailed(String detail) { return "Firebase hesabı oluşturulamadı: " + detail; }

    // Genel (GlobalExceptionHandler)
    public static final String INVALID_REQUEST = "Geçersiz istek.";
    public static final String INVALID_BODY = "Geçersiz istek gövdesi.";
    public static final String DUPLICATE_RECORD = "Bu kayıt zaten mevcut.";
    public static final String REQUEST_FAILED = "İstek işlenemedi.";
    public static final String SERVER_ERROR = "Sunucu hatası.";
}

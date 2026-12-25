import Foundation

enum AppConfig {
    /// `true`  → Firebase ve sunucu olmadan, bellek içi demo veriyle çalışır (hemen denemek için).
    /// `false` → Gerçek Firebase Auth + MongoDB destekli API kullanılır.
    ///           Önce README.md'deki kurulum adımlarını (GoogleService-Info.plist, backend) tamamlayın.
    static let useDemoServices = false

    /// Spring Boot (Java) + MongoDB API adresi. Gerçek cihazda Mac'inizin yerel IP'sini, üretimde HTTPS adresini yazın.
    static let apiBaseURL = URL(string: "http://172.20.10.9:3000/api")!

    /// Öğrenci e-postaları `isim.soyisim@<alan adı>` biçimindedir (numara içermez).
    /// Doğru alan adını okul BİDB'si ile doğrulayın.
    static let studentEmailDomain = "std.yeditepe.edu.tr"

    /// Öğrenci e-postasının doğrulanmasını zorunlu kılar (okul posta kutusuna sahip olmayanlar giremez).
    static let requireEmailVerification = true

    /// Kullanıcı yalnızca `isim.soyisim` yazarsa okul alan adını ekler; küçük harfe çevirir.
    static func studentEmail(from input: String) -> String {
        let s = input.trimmed.lowercased()
        return s.contains("@") ? s : "\(s)@\(studentEmailDomain)"
    }

    /// Okul alan adındaki, yerel kısmı boş olmayan bir e-posta mı?
    static func isStudentEmail(_ email: String) -> Bool {
        let suffix = "@\(studentEmailDomain)"
        return email.hasSuffix(suffix) && email.count > suffix.count
    }
}

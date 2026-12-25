import Foundation
import FirebaseCore
import FirebaseAuth

/// Firebase Authentication üzerinden e-posta/şifre girişi.
/// Öğrenci e-postası `isim.soyisim@<alan adı>` biçimindedir (bkz. `AppConfig`).
final class FirebaseAuthService: AuthService {
    /// `GoogleService-Info.plist` pakette yoksa `FirebaseApp.configure()` çöker; önce kontrol ederiz.
    static var isConfigured: Bool {
        Bundle.main.path(forResource: "GoogleService-Info", ofType: "plist") != nil
    }

    init() {
        if FirebaseApp.app() == nil && Self.isConfigured { FirebaseApp.configure() }
    }

    var currentSession: AuthSession? {
        guard FirebaseApp.app() != nil else { return nil }
        return Auth.auth().currentUser.map(Self.map)
    }

    func signUp(email: String, password: String) async throws -> AuthSession {
        try ensureConfigured()
        do {
            // Doğrulama maili burada GÖNDERİLMEZ: profil (öğrenci numarası) sunucuda kabul edilmeden mail gitmesin.
            // Mail, profil kaydı başarılı olunca `SessionViewModel` tarafından gönderilir.
            let result = try await Auth.auth().createUser(withEmail: email, password: password)
            return Self.map(result.user)
        } catch { throw Self.translate(error) }
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        try ensureConfigured()
        do {
            let result = try await Auth.auth().signIn(withEmail: email, password: password)
            return Self.map(result.user)
        } catch { throw Self.translate(error) }
    }

    func signOut() throws {
        guard FirebaseApp.app() != nil else { return }
        try Auth.auth().signOut()
    }

    func resendVerification() async throws {
        guard let user = Auth.auth().currentUser else { throw ServiceError.unauthorized }
        do { try await user.sendEmailVerification() } catch { throw Self.translate(error) }
    }

    func reloadSession() async throws -> AuthSession? {
        guard let user = Auth.auth().currentUser else { return nil }
        do {
            try await user.reload()
            // ID token önbelleğe alınır ve "email_verified" bilgisini ~1 saat eski tutar; backend bu token'a bakar.
            // Doğrulamadan sonra mutlaka yenilenmeli, yoksa backend "e-posta doğrulanmamış" demeye devam eder.
            _ = try await user.getIDTokenResult(forcingRefresh: true)
        } catch { throw Self.translate(error) }
        return Auth.auth().currentUser.map(Self.map)
    }

    func sendPasswordReset(email: String) async throws {
        try ensureConfigured()
        do { try await Auth.auth().sendPasswordReset(withEmail: email) } catch { throw Self.translate(error) }
    }

    func idToken() async throws -> String {
        guard let user = Auth.auth().currentUser else { throw ServiceError.unauthorized }
        do { return try await user.getIDToken() } catch { throw ServiceError.unauthorized }
    }

    // MARK: -

    private func ensureConfigured() throws {
        guard FirebaseApp.app() != nil else {
            throw ServiceError.message("Firebase yapılandırılmamış. GoogleService-Info.plist dosyasını projeye ekleyin (README).")
        }
    }

    private static func map(_ user: User) -> AuthSession {
        AuthSession(uid: user.uid, email: user.email ?? "", isEmailVerified: user.isEmailVerified)
    }

    private static func translate(_ error: Error) -> ServiceError {
        let ns = error as NSError
        guard ns.domain == AuthErrorDomain, let code = AuthErrorCode(rawValue: ns.code) else {
            return .message(error.localizedDescription)
        }
        switch code {
        case .wrongPassword, .invalidCredential, .userNotFound: return .message("E-posta veya şifre hatalı.")
        case .emailAlreadyInUse: return .message("Bu e-posta ile zaten bir hesap var. \"Zaten hesabım var\" diyerek giriş yapmayı deneyin.")
        case .weakPassword: return .message("Şifre en az 6 karakter olmalı.")
        case .invalidEmail: return .message("Geçersiz e-posta adresi.")
        case .networkError: return .message("Ağ bağlantısı kurulamadı.")
        case .tooManyRequests: return .message("Çok fazla deneme yapıldı. Biraz sonra tekrar deneyin.")
        case .userDisabled: return .message("Bu hesap devre dışı bırakılmış.")
        default: return .message(error.localizedDescription)
        }
    }
}

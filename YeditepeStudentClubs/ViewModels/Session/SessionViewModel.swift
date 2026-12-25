import Foundation
import Observation

/// Oturum durumu. Kök görünüm `phase`'e göre ekran seçer; diğer ViewModel'ler kullanıcıyı buradan okur.
@MainActor @Observable
final class SessionViewModel {
    /// Kayıtta girilen profil bilgileri ve kaydın neden tamamlanamadığı; profil ekranına taşınır.
    struct ProfileDraft: Equatable {
        var number = ""
        var fullName = ""
        var department = ""
        var message: String?
    }

    enum Phase: Equatable {
        case launching
        case signedOut
        case needsVerification(email: String)
        case needsProfile(email: String, draft: ProfileDraft)
        case signedIn(AppUser)
    }

    private(set) var phase: Phase = .launching

    private let auth: AuthService
    private let api: ClubsAPI
    private let store: DataStore

    init(auth: AuthService, api: ClubsAPI, store: DataStore) {
        self.auth = auth
        self.api = api
        self.store = store
    }

    var currentUser: AppUser? {
        if case .signedIn(let u) = phase { return u }
        return nil
    }

    // MARK: Açılış

    func bootstrap() async {
        guard let session = auth.currentSession else { phase = .signedOut; return }
        do { try await enter(session) } catch {
            try? auth.signOut()
            phase = .signedOut
        }
    }

    // MARK: Giriş / kayıt

    func signInStudent(email: String, password: String) async throws {
        let s = try await auth.signIn(email: AppConfig.studentEmail(from: email), password: password)
        try await enter(s)
    }

    func signUpStudent(email: String, number: String, fullName: String, department: String, password: String) async throws {
        let s = try await auth.signUp(email: AppConfig.studentEmail(from: email), password: password)
        do { _ = try await api.registerStudent(studentNumber: number, fullName: fullName, department: department) } catch {
            // Firebase hesabı açıldı; hata ve girilen bilgiler profil ekranında gösterilir.
            phase = .needsProfile(email: s.email, draft: ProfileDraft(number: number, fullName: fullName, department: department,
                                                                      message: error.localizedDescription))
            return
        }
        await sendVerificationIfNeeded(s)
        try await enter(s)
    }

    func signInClub(email: String, password: String) async throws {
        let s = try await auth.signIn(email: email, password: password)
        try await enter(s)
    }

    func completeProfile(number: String, fullName: String, department: String) async throws {
        guard let s = auth.currentSession else { phase = .signedOut; return }
        _ = try await api.registerStudent(studentNumber: number, fullName: fullName, department: department)
        await sendVerificationIfNeeded(s)
        try await enter(s)
    }

    /// Profil sunucuda kabul edildikten SONRA doğrulama e-postası gönderir; böylece reddedilen kayıtlar için mail gitmez.
    private func sendVerificationIfNeeded(_ session: AuthSession) async {
        guard AppConfig.requireEmailVerification, !session.isEmailVerified else { return }
        try? await auth.resendVerification()
    }

    func updateProfile(number: String, fullName: String, department: String) async throws {
        phase = .signedIn(try await api.updateProfile(studentNumber: number, fullName: fullName, department: department))
    }

    func deleteAccount() async throws {
        try await api.deleteAccount()
        signOut()
    }

    /// E-posta doğrulandı mı diye yeniden kontrol eder; hâlâ doğrulanmadıysa `false` döner.
    @discardableResult
    func recheckVerification() async throws -> Bool {
        guard let s = try await auth.reloadSession() else { phase = .signedOut; return false }
        try await enter(s)
        if case .needsVerification = phase { return false }
        return true
    }

    func resendVerification() async throws { try await auth.resendVerification() }

    func sendPasswordReset(email: String) async throws { try await auth.sendPasswordReset(email: email) }

    func signOut() {
        try? auth.signOut()
        store.reset()
        phase = .signedOut
    }

    // MARK: -

    private func enter(_ session: AuthSession) async throws {
        if AppConfig.requireEmailVerification && !session.isEmailVerified {
            phase = .needsVerification(email: session.email)
            return
        }
        guard let user = try await api.me() else {
            phase = .needsProfile(email: session.email, draft: ProfileDraft())
            return
        }
        await store.refresh(for: user)
        phase = .signedIn(user)
    }
}

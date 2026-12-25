import Foundation
import Observation

/// Giriş / kayıt ekranının durumu ve eylemleri.
@MainActor @Observable
final class AuthViewModel {
    enum Kind: String, CaseIterable, Identifiable {
        case student = "Öğrenci", club = "Kulüp"
        var id: String { rawValue }
    }

    var kind: Kind = .student
    var isSignUp = false
    var number = ""
    var fullName = ""
    var department = ""
    var email = ""
    var password = ""
    private(set) var busy = false
    private(set) var message: String?
    private(set) var messageIsSuccess = false

    private let session: SessionViewModel

    init(session: SessionViewModel) { self.session = session }

    // MARK: Türetilmiş durum

    var canSubmit: Bool {
        guard password.count >= 6, !busy else { return false }
        switch kind {
        case .student:
            guard AppConfig.isStudentEmail(AppConfig.studentEmail(from: email)) else { return false }
            return !isSignUp || (StudentNumber.isValid(number) && !fullName.trimmed.isEmpty)
        case .club:
            return email.contains("@")
        }
    }

    var submitTitle: String { isSignUp && kind == .student ? "Hesap Oluştur" : "Giriş Yap" }
    var toggleSignUpTitle: String { isSignUp ? "Zaten hesabım var" : "Okul e-postamla hesap oluştur" }

    var showsDemoHint: Bool { AppConfig.useDemoServices }
    var demoStudentLine: String { "Öğrenci: \(DemoBackend.studentEmail) / \(DemoBackend.password)" }
    var demoClubLine: String { "Kulüp: \(DemoBackend.clubEmail) / \(DemoBackend.password)" }

    // MARK: Eylemler

    func kindDidChange() { message = nil; password = ""; email = "" }

    func toggleSignUp() { isSignUp.toggle(); message = nil }

    func fillDemoCredentials() {
        email = kind == .student ? DemoBackend.studentEmail : DemoBackend.clubEmail
        password = DemoBackend.password
        isSignUp = false
    }

    func submit() async {
        busy = true; message = nil
        defer { busy = false }
        do {
            switch kind {
            case .student where isSignUp:
                try await session.signUpStudent(email: email, number: number.trimmed, fullName: fullName.trimmed,
                                                department: department.trimmed, password: password)
            case .student:
                try await session.signInStudent(email: email, password: password)
            case .club:
                try await session.signInClub(email: email.trimmed, password: password)
            }
        } catch {
            show(error.localizedDescription, success: false)
        }
    }

    func resetPassword() async {
        let target = kind == .student ? AppConfig.studentEmail(from: email) : email.trimmed
        guard kind == .student ? !email.trimmed.isEmpty : target.contains("@") else {
            show("Önce e-posta adresinizi yazın.", success: false)
            return
        }
        do {
            try await session.sendPasswordReset(email: target)
            show("Şifre sıfırlama bağlantısı \(target) adresine gönderildi.", success: true)
        } catch {
            show(error.localizedDescription, success: false)
        }
    }

    private func show(_ text: String, success: Bool) { message = text; messageIsSuccess = success }
}

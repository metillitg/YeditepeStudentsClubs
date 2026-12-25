import Foundation

struct AuthSession: Equatable {
    let uid: String
    let email: String
    let isEmailVerified: Bool
}

/// Kimlik doğrulama (Firebase Auth). Gerçeği `FirebaseAuthService`, demo hâli `DemoBackend`.
protocol AuthService: AnyObject {
    var currentSession: AuthSession? { get }
    /// Hesabı açar; doğrulama e-postası GÖNDERMEZ (bkz. `resendVerification`).
    func signUp(email: String, password: String) async throws -> AuthSession
    func signIn(email: String, password: String) async throws -> AuthSession
    func signOut() throws
    func resendVerification() async throws
    func reloadSession() async throws -> AuthSession?
    func sendPasswordReset(email: String) async throws
    /// Backend'e gönderilecek Firebase ID token'ı.
    func idToken() async throws -> String
}

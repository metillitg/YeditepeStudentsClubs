import Foundation
import Observation

@MainActor @Observable
final class VerifyEmailViewModel {
    let email: String
    private(set) var busy = false
    private(set) var message: String?
    private(set) var isSuccess = false

    private let session: SessionViewModel

    init(email: String, session: SessionViewModel) {
        self.email = email
        self.session = session
    }

    func confirmVerified() async {
        await run {
            if try await !self.session.recheckVerification() {
                throw ServiceError.message("E-posta henüz doğrulanmamış.")
            }
        }
    }

    func resend() async {
        await run {
            try await self.session.resendVerification()
            self.message = "Doğrulama e-postası tekrar gönderildi."
            self.isSuccess = true
        }
    }

    func signOut() { session.signOut() }

    private func run(_ work: () async throws -> Void) async {
        busy = true; message = nil
        defer { busy = false }
        do { try await work() } catch { message = error.localizedDescription; isSuccess = false }
    }
}

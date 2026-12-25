import Foundation
import Observation

/// Kulübün taratması için kısa ömürlü öğrenci QR'ı; düzenli yenilenir.
@MainActor @Observable
final class MyQRViewModel {
    private(set) var token: String?
    private(set) var error: String?

    private let api: ClubsAPI
    private let session: SessionViewModel

    init(api: ClubsAPI, session: SessionViewModel) {
        self.api = api
        self.session = session
    }

    var fullName: String? { session.currentUser?.fullName }
    var studentNumberText: String { "No: \(session.currentUser?.studentNumber ?? "-")" }
    var qrString: String? { token.map { QRPayload.studentString(token: $0) } }
    var showsRawCode: Bool { AppConfig.useDemoServices }

    /// Görünüm kaybolunca (task iptal edilince) durur.
    func keepTokenFresh() async {
        while !Task.isCancelled {
            do { token = try await api.studentQRToken(); error = nil }
            catch { self.error = error.localizedDescription }
            try? await Task.sleep(for: .seconds(40))
        }
    }
}

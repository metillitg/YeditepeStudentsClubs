import Foundation
import Observation

/// Kulübün ekranda gösterdiği, öğrencilerin okutacağı etkinlik QR'ı (birkaç saniyede bir yenilenir).
@MainActor @Observable
final class EventQRViewModel {
    let event: ClubEvent
    private(set) var token: String?
    private(set) var error: String?

    private let api: ClubsAPI

    init(event: ClubEvent, api: ClubsAPI) {
        self.event = event
        self.api = api
    }

    var qrString: String? { token.map { QRPayload.eventString(id: event.id, token: $0) } }
    var showsRawCode: Bool { AppConfig.useDemoServices }

    func keepTokenFresh() async {
        while !Task.isCancelled {
            do { token = try await api.eventCheckInToken(eventId: event.id); error = nil }
            catch { self.error = error.localizedDescription }
            try? await Task.sleep(for: .seconds(25))
        }
    }
}

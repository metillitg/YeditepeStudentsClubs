import Foundation
import Observation

/// Öğrenci, etkinlik girişindeki QR'ı tarayarak kendi yoklamasını verir.
@MainActor @Observable
final class SelfCheckInViewModel {
    private(set) var busy = false
    private(set) var result: ScanResult?
    /// Kod kamerada kaldıkça tekrar bildirilir (token da yenilenir); kaydı alınan etkinlik yeniden gönderilmez.
    private var lastRecorded: (eventId: String, result: ScanResult)?

    private let api: ClubsAPI
    private let store: DataStore

    init(api: ClubsAPI, store: DataStore) {
        self.api = api
        self.store = store
    }

    func handle(_ raw: String) async {
        guard !busy else { return }
        guard case .event(let id, let token)? = QRPayload.parse(raw) else {
            result = .failure("Bu bir etkinlik QR kodu değil."); return
        }
        if let last = lastRecorded, last.eventId == id { result = last.result; return }
        busy = true
        defer { busy = false }
        do {
            let record = try await api.selfCheckIn(eventId: id, token: token)
            let title = store.events.first { $0.id == record.eventId }?.title ?? "Etkinlik"
            let success = ScanResult.success("Yoklamaya kaydın alındı: \(title)")
            lastRecorded = (id, success)
            result = success
        } catch {
            result = .failure(error)
        }
    }
}

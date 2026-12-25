import Foundation
import Observation

/// Kulüp, öğrencinin QR'ını okutarak yoklama alır (tarama sürekli açık kalır).
@MainActor @Observable
final class StudentScanViewModel {
    let event: ClubEvent
    private(set) var busy = false
    private(set) var result: ScanResult?
    /// Kod kamerada kaldıkça tekrar bildirilir; son kaydedilen kod yeniden gönderilmez.
    private var lastRecorded: (token: String, result: ScanResult)?

    private let api: ClubsAPI
    private let onRecord: (AttendanceRecord) -> Void

    init(event: ClubEvent, api: ClubsAPI, onRecord: @escaping (AttendanceRecord) -> Void) {
        self.event = event
        self.api = api
        self.onRecord = onRecord
    }

    func handle(_ raw: String) async {
        guard !busy else { return }
        guard case .student(let token)? = QRPayload.parse(raw) else {
            result = .failure("Bu bir öğrenci QR kodu değil."); return
        }
        if let last = lastRecorded, last.token == token { result = last.result; return }
        busy = true
        defer { busy = false }
        do {
            let r = try await api.checkIn(eventId: event.id, studentNumber: nil, studentToken: token)
            onRecord(r)
            let success = ScanResult.checkedIn(r)
            lastRecorded = (token, success)
            result = success
        } catch {
            result = .failure(error)
        }
    }
}

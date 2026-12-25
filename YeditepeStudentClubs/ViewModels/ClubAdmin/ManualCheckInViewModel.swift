import Foundation
import Observation

/// Öğrenci numarasını elle girerek yoklamaya ekleme.
@MainActor @Observable
final class ManualCheckInViewModel {
    var number = ""
    private(set) var busy = false
    private(set) var result: ScanResult?

    private let event: ClubEvent
    private let api: ClubsAPI
    private let onRecord: (AttendanceRecord) -> Void

    init(event: ClubEvent, api: ClubsAPI, onRecord: @escaping (AttendanceRecord) -> Void) {
        self.event = event
        self.api = api
        self.onRecord = onRecord
    }

    var canAdd: Bool { !busy && StudentNumber.isValid(number) }

    func add() async {
        busy = true; result = nil
        defer { busy = false }
        do {
            let r = try await api.checkIn(eventId: event.id, studentNumber: number, studentToken: nil)
            onRecord(r)
            result = .checkedIn(r)
            number = ""
        } catch {
            result = .failure(error)
        }
    }
}

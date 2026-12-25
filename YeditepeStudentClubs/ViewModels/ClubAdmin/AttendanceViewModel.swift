import Foundation
import Observation

/// Etkinlik yoklama listesi ve yoklama alma yöntemlerinin sayfaları.
@MainActor @Observable
final class AttendanceViewModel {
    let event: ClubEvent
    private(set) var records: [AttendanceRecord] = []
    private(set) var loading = true
    private(set) var error: String?
    var showsScanner = false
    var showsEventQR = false
    var showsManual = false
    var pendingDelete: AttendanceRecord?

    private let api: ClubsAPI

    init(event: ClubEvent, api: ClubsAPI) {
        self.event = event
        self.api = api
    }

    /// Yoklama alma yöntemlerinin (QR tarama, QR gösterme, manuel) açık olup olmadığı. Zamanla değişir;
    /// görünüm `TimelineView` ile periyodik olarak tekrar sorar.
    func canTakeAttendance(at now: Date) -> Bool { event.attendanceAvailability(at: now) == .open }

    /// Yoklama alınamıyorsa nedenini açıklayan metin; açıksa `nil`.
    func unavailableText(at now: Date) -> String? {
        switch event.attendanceAvailability(at: now) {
        case .open: nil
        case .notStarted(let opensAt): "Yoklama, etkinlik başladığında açılır (\(Fmt.dateTime.string(from: opensAt)))."
        case .closed: "Etkinlik sona erdi; yoklama kapandı. Katılımcı listesini aşağıda görebilirsin."
        }
    }

    var attendeesTitle: String { "Katılanlar (\(records.count))" }

    func displayName(_ r: AttendanceRecord) -> String {
        r.studentName.isEmpty ? "Uygulamaya kayıtsız öğrenci" : r.studentName
    }

    func timeText(_ r: AttendanceRecord) -> String { Fmt.time.string(from: r.checkedInAt) }

    func load() async {
        do { records = try await api.attendance(eventId: event.id); error = nil }
        catch { self.error = error.localizedDescription }
        loading = false
    }

    var deleteDialogIsPresented: Bool {
        get { pendingDelete != nil }
        set { if !newValue { pendingDelete = nil } }
    }

    func delete(_ record: AttendanceRecord) async {
        do {
            try await api.deleteAttendance(eventId: event.id, recordId: record.id)
            records.removeAll { $0.id == record.id }
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    /// Tarama/manuel girişten dönen yeni kaydı listenin başına ekler.
    func add(_ record: AttendanceRecord) { records.insert(record, at: 0) }
}

import Foundation
import Observation

/// Etkinlik oluştur / düzenle formu.
@MainActor @Observable
final class EventEditorViewModel {
    /// Taslakla çakışan mevcut bir etkinlik.
    struct Clash: Identifiable {
        let event: ClubEvent
        let subtitle: String
        var id: String { event.id }
    }

    static let capacityRange = 1...100_000

    var draft: ClubEvent
    var limitsCapacity: Bool
    var capacityText: String
    private(set) var busy = false
    private(set) var error: String?

    private let store: DataStore

    init(initial: ClubEvent, store: DataStore) {
        self.draft = initial
        self.limitsCapacity = initial.capacity != nil
        self.capacityText = String(initial.capacity ?? 50)
        self.store = store
    }

    var title: String { draft.id.isEmpty ? "Yeni Etkinlik" : "Etkinliği Düzenle" }

    /// Kota kapalıysa `nil`; açık ama geçersiz sayıysa kaydetme kapalıdır.
    private var capacity: Int? {
        guard limitsCapacity, let n = Int(capacityText.trimmed), Self.capacityRange.contains(n) else { return nil }
        return n
    }

    var isValid: Bool {
        (!limitsCapacity || capacity != nil) &&
        !draft.title.trimmed.isEmpty && !draft.location.trimmed.isEmpty && draft.endDate > draft.startDate
    }

    var canSave: Bool { isValid && !busy }

    var clashes: [Clash] {
        ConflictDetector.conflicts(with: draft, in: store.events).map {
            Clash(event: $0, subtitle: "\(store.club($0.clubId)?.name ?? "") · \(Fmt.range($0))")
        }
    }

    /// Başlangıç bitişe yaklaştığında/geçtiğinde bitişi 1 saat sonrasına taşır.
    func startDateDidChange() {
        if draft.endDate <= draft.startDate { draft.endDate = draft.startDate.addingTimeInterval(3_600) }
    }

    /// Başarılıysa `true` döner (görünüm kapanır).
    func save() async -> Bool {
        busy = true; error = nil
        defer { busy = false }
        draft.title = draft.title.trimmed
        draft.location = draft.location.trimmed
        draft.capacity = capacity
        do { try await store.save(draft); return true }
        catch { self.error = error.localizedDescription; return false }
    }
}

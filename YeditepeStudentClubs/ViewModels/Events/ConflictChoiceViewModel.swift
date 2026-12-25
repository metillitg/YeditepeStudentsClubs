import Foundation
import Observation

/// Planındaki bir etkinlikle çakışan etkinliğe "Katılacağım" denince açılan seçim sayfası.
@MainActor @Observable
final class ConflictChoiceViewModel {
    private(set) var error: String?

    private let event: ClubEvent
    private let clashes: [ClubEvent]
    private let store: DataStore

    init(event: ClubEvent, clashes: [ClubEvent], store: DataStore) {
        self.event = event
        self.clashes = clashes
        self.store = store
    }

    var newRow: EventRowItem { EventRowItem(event, store: store) }
    var clashRows: [EventRowItem] { clashes.map { EventRowItem($0, store: store) } }

    /// Bunu seç, çakışanları plandan çıkar. Başarılıysa `true` döner (sayfa kapanır).
    func replaceClashes() async -> Bool { await run { try await self.store.choose(self.event, over: self.clashes) } }

    /// İkisini de planda tut. Başarılıysa `true` döner (sayfa kapanır).
    func keepBoth() async -> Bool { await run { try await self.store.setGoing(self.event, true) } }

    private func run(_ work: () async throws -> Void) async -> Bool {
        error = nil
        do { try await work(); return true } catch { self.error = error.localizedDescription; return false }
    }
}

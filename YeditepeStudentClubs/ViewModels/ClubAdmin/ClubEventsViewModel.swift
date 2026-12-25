import Foundation
import Observation

/// Kulübün kendi etkinlik listesi: yaklaşan/geçmiş, ekleme, düzenleme, silme.
@MainActor @Observable
final class ClubEventsViewModel {
    /// Listedeki bir etkinlik ve çakışma özeti.
    struct Item: Identifiable {
        let event: ClubEvent
        let subtitle: String
        let clashCount: Int
        /// "Katılacağım" diyen öğrenci sayısı; henüz yüklenmediyse `nil`.
        let goingCount: Int?
        /// Kota varsa "12/50 kişi", yoksa "12 kişi".
        var goingText: String? {
            goingCount.map { n in "\(event.capacity.map { "\(n)/\($0)" } ?? "\(n)") kişi planına ekledi" }
        }
        var id: String { event.id }
    }

    let clubId: String
    var editing: ClubEvent?
    var pendingDelete: ClubEvent?
    private(set) var error: String?

    private var goingCounts: [String: Int] = [:]

    private let api: ClubsAPI
    private let store: DataStore
    private let session: SessionViewModel

    init(clubId: String, api: ClubsAPI, store: DataStore, session: SessionViewModel) {
        self.clubId = clubId
        self.api = api
        self.store = store
        self.session = session
    }

    private var mine: [ClubEvent] { store.events(of: clubId) }

    var upcoming: [Item] {
        mine.filter { $0.endDate >= Date() }.sorted { $0.startDate < $1.startDate }.map(item)
    }

    var past: [Item] {
        mine.filter { $0.endDate < Date() }.sorted { $0.startDate > $1.startDate }.map(item)
    }

    private func item(_ e: ClubEvent) -> Item {
        Item(event: e,
             subtitle: "\(Fmt.dateTime.string(from: e.startDate)) · \(e.location)",
             clashCount: ConflictDetector.conflicts(with: e, in: store.events).count,
             goingCount: goingCounts[e.id])
    }

    var deleteDialogIsPresented: Bool {
        get { pendingDelete != nil }
        set { if !newValue { pendingDelete = nil } }
    }

    func addEvent() { editing = .blank(clubId: clubId) }

    func loadGoingCounts() async {
        do { goingCounts = try await api.goingCounts(clubId: clubId); error = nil }
        catch { self.error = error.localizedDescription }
    }

    func refresh() async {
        await store.refresh(for: session.currentUser)
        await loadGoingCounts()
    }

    func delete(_ event: ClubEvent) async {
        do { try await store.delete(event) } catch { self.error = error.localizedDescription }
    }
}

import Foundation
import Observation

/// Etkinlik detayı: öğrenci için "Katılacağım" ve çakışma çözümü, sahip kulüp için yoklama girişi.
@MainActor @Observable
final class EventDetailViewModel {
    let event: ClubEvent
    var showsConflictChoice = false
    var error: String?

    private let store: DataStore
    private let session: SessionViewModel

    init(event: ClubEvent, store: DataStore, session: SessionViewModel) {
        self.event = event
        self.store = store
        self.session = session
    }

    /// Store'daki güncel hâl (düzenlenmiş olabilir); silinmişse açılışta verilen kopya.
    var current: ClubEvent { store.events.first { $0.id == event.id } ?? event }
    var club: Club? { store.club(current.clubId) }
    var clubColorHex: String? { club?.colorHex }

    var isStudent: Bool { session.currentUser?.role == .student }
    var isOwner: Bool { session.currentUser?.role == .club && session.currentUser?.clubId == current.clubId }
    var isGoing: Bool { store.goingIDs.contains(current.id) }

    var dateText: String {
        let start = Fmt.dayLong.string(from: current.startDate)
        return current.spansMultipleDays ? "\(start) – \(Fmt.dayLong.string(from: current.endDate))" : start
    }
    var timeRangeText: String { Fmt.range(current) }
    var capacityText: String? {
        guard let capacity = current.capacity else { return nil }
        guard let left = current.remainingCapacity else { return "Kota: \(capacity) kişi" }
        return "Kota: \(capacity) kişi · " + (current.isFull ? "dolu" : "\(left) yer kaldı")
    }
    /// Kota dolu ve öğrenci planında değil: ekleyemez. Planındaysa çıkabilir.
    var isFullForMe: Bool { current.isFull && !isGoing }
    var goingButtonTitle: String { isFullForMe ? "Kota dolu" : (isGoing ? "Katılacaksın" : "Katılacağım") }

    /// Kotalı etkinlikte kalan yeri ekran açılınca tazeler.
    func refreshCapacity() async {
        if current.capacity != nil { await store.reloadEvents() }
    }

    /// Aynı saatte olan diğer etkinlikler (planda olsun olmasın).
    var clashRows: [EventRowItem] {
        ConflictDetector.conflicts(with: current, in: store.events).map { EventRowItem($0, store: store) }
    }

    /// Öğrencinin zaten planında olup bu etkinlikle çakışanlar.
    var goingConflicts: [ClubEvent] { store.goingConflicts(with: current) }

    private func setGoing(_ going: Bool) async {
        do { try await store.setGoing(current, going) } catch { self.error = error.localizedDescription }
    }

    func toggleGoing() async {
        if isGoing {
            await setGoing(false)
        } else if goingConflicts.isEmpty {
            await setGoing(true)
        } else {
            showsConflictChoice = true
        }
    }
}

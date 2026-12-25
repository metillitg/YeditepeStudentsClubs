import Foundation

/// Etkinlik satırının ekranda göstereceği her şey. Görünüm yalnızca bunu çizer (Store'a bakmaz).
struct EventRowItem: Identifiable, Hashable {
    let event: ClubEvent
    let clubName: String
    let clubColorHex: String?
    let isGoing: Bool
    let conflictCount: Int

    var id: String { event.id }
    /// Öğrenci zaten katılıyorsa doluluk onu ilgilendirmez.
    var showsFull: Bool { event.isFull && !isGoing }
    var startText: String { Fmt.time.string(from: event.startDate) }
    /// Başka bir günde bitiyorsa saat yerine bitiş günü.
    var endText: String { (event.spansMultipleDays ? Fmt.dayShort : Fmt.time).string(from: event.endDate) }

    @MainActor
    init(_ event: ClubEvent, store: DataStore, conflictCount: Int = 0) {
        let club = store.club(event.clubId)
        self.event = event
        self.clubName = club?.name ?? ""
        self.clubColorHex = club?.colorHex
        self.isGoing = store.goingIDs.contains(event.id)
        self.conflictCount = conflictCount
    }
}

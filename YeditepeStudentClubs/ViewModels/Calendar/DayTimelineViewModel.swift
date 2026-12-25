import Foundation
import Observation

/// Bir günün saatlik görünümü: çakışan etkinlikler yan yana sütunlarda; altında çakışma kartları.
@MainActor @Observable
final class DayTimelineViewModel {
    /// Zaman çizelgesindeki bir etkinlik bloğu. Ölçüler saat cinsindendir; görünüm piksele çevirir.
    struct Block: Identifiable {
        let event: ClubEvent
        let clubName: String
        let clubColorHex: String?
        let isGoing: Bool
        let column: Int
        let columns: Int
        /// `firstHour`'dan itibaren başlangıç ofseti (saat).
        let topHours: Double
        let durationHours: Double
        var id: String { event.id }
    }

    struct ConflictMember: Identifiable {
        let event: ClubEvent
        let clubName: String
        let clubColorHex: String?
        let rangeText: String
        let isGoing: Bool
        var id: String { event.id }
    }

    struct ConflictCard: Identifiable {
        let id: Int
        let members: [ConflictMember]
    }

    let day: Date
    let onlyMine: Bool
    var error: String?

    private let store: DataStore
    private let cal = Calendar.app

    init(day: Date, onlyMine: Bool, store: DataStore) {
        self.day = day
        self.onlyMine = onlyMine
        self.store = store
    }

    var title: String { Fmt.dayLong.string(from: day) }

    private var events: [ClubEvent] {
        let all = store.events(on: day)
        return all.filter { onlyMine ? store.goingIDs.contains($0.id) : !$0.isPast }
    }

    private var dayStart: Date { cal.startOfDay(for: day) }

    private func minutes(_ date: Date) -> Double {
        min(max(date.timeIntervalSince(dayStart) / 60, 0), 24 * 60)
    }

    // MARK: Saat aralığı

    var firstHour: Int {
        max(Int((events.map { minutes($0.startDate) }.min() ?? 480) / 60) - 1, 0)
    }

    private var lastHour: Int {
        min(Int(ceil((events.map { minutes($0.endDate) }.max() ?? 1200) / 60)) + 1, 24)
    }

    var hours: [Int] { Array(firstHour...max(lastHour, firstHour + 1)) }

    func hourLabel(_ hour: Int) -> String { String(format: "%02d:00", hour % 24) }

    // MARK: Bloklar

    var blocks: [Block] {
        let first = firstHour
        return ConflictDetector.timelineLayout(events).map { item in
            let e = item.event
            let club = store.club(e.clubId)
            return Block(
                event: e,
                clubName: club?.name ?? "",
                clubColorHex: club?.colorHex,
                isGoing: store.goingIDs.contains(e.id),
                column: item.column,
                columns: item.columns,
                topHours: minutes(e.startDate) / 60 - Double(first),
                durationHours: (minutes(e.endDate) - minutes(e.startDate)) / 60)
        }
    }

    // MARK: Çakışma kartları

    var conflictCards: [ConflictCard] {
        ConflictDetector.groups(in: events).enumerated().map { index, group in
            ConflictCard(id: index, members: group.map { e in
                let club = store.club(e.clubId)
                return ConflictMember(event: e, clubName: club?.name ?? "", clubColorHex: club?.colorHex,
                                      rangeText: Fmt.range(e), isGoing: store.goingIDs.contains(e.id))
            })
        }
    }

    /// Kartta "Bunu seç": seçileni plana ekler, kendisiyle çakışan diğerlerini plandan çıkarır.
    func choose(_ member: ConflictMember, in card: ConflictCard) async {
        let others = card.members.map(\.event).filter { ConflictDetector.overlaps($0, member.event) }
        do { try await store.choose(member.event, over: others) } catch { self.error = error.localizedDescription }
    }
}

import Foundation
import Observation

/// Öğrenci takvimi: "Takvim / Liste / Planım" görünümleri, ay ızgarası, seçili gün ve çakışma özetleri.
/// Takvim ve Liste bitmiş etkinlikleri göstermez; Planım öğrencinin geçmişini de gösterir.
@MainActor @Observable
final class CalendarViewModel {
    enum Scope: String, CaseIterable, Identifiable {
        case all = "Takvim", list = "Liste", mine = "Planım"
        var id: String { rawValue }
    }

    /// Listede aynı gün başlayan etkinlikler.
    struct DayGroup: Identifiable {
        let id: Date
        let title: String
        let rows: [EventRowItem]
    }

    /// Ay ızgarasındaki bir günün hücresi.
    struct DayCell: Identifiable {
        let date: Date
        let number: Int
        let isSelected: Bool
        let isToday: Bool
        let hasConflict: Bool
        let dotColorHexes: [String?]
        let accessibilityLabel: String
        var id: Date { date }
    }

    var scope: Scope = .all
    private(set) var month = Calendar.app.startOfMonth(for: .now)
    private(set) var selected = Calendar.app.startOfDay(for: .now)

    private let store: DataStore
    private let session: SessionViewModel
    private let cal = Calendar.app

    init(store: DataStore, session: SessionViewModel) {
        self.store = store
        self.session = session
    }

    // MARK: Durum

    var isLoadingInitially: Bool { store.isLoading && store.events.isEmpty }

    var errorMessage: String? {
        get { store.errorMessage }
        set { store.errorMessage = newValue }
    }

    // MARK: Ay ızgarası

    var monthTitle: String { Fmt.monthYear.string(from: month).capitalized(with: Locale(identifier: "tr_TR")) }

    var weekdaySymbols: [String] { cal.veryShortStandaloneWeekdaySymbols.rotated(by: cal.firstWeekday - 1) }

    /// `nil` = ayın ilk gününden önceki boş hücre.
    var gridCells: [DayCell?] {
        guard let range = cal.range(of: .day, in: .month, for: month) else { return [] }
        let offset = (cal.component(.weekday, from: month) - cal.firstWeekday + 7) % 7
        var out: [DayCell?] = Array(repeating: nil, count: offset)
        for d in range {
            if let date = cal.date(byAdding: .day, value: d - 1, to: month) { out.append(cell(for: date)) }
        }
        return out
    }

    private func cell(for day: Date) -> DayCell {
        let evs = store.events(on: day, in: visibleEvents)
        let hasConflict = !ConflictDetector.groups(in: evs).isEmpty
        return DayCell(
            date: day,
            number: cal.component(.day, from: day),
            isSelected: cal.isDate(day, inSameDayAs: selected),
            isToday: cal.isDateInToday(day),
            hasConflict: hasConflict,
            dotColorHexes: evs.prefix(3).map { store.club($0.clubId)?.colorHex },
            accessibilityLabel: "\(Fmt.dayLong.string(from: day)), \(evs.count) etkinlik\(hasConflict ? ", çakışma var" : "")")
    }

    // MARK: Seçili gün

    private var visibleEvents: [ClubEvent] {
        store.events.filter { scope == .mine ? store.goingIDs.contains($0.id) : !$0.isPast }
    }

    private var dayEvents: [ClubEvent] { store.events(on: selected, in: visibleEvents) }

    var selectedDayTitle: String { Fmt.dayLong.string(from: selected) }
    var selectedDay: Date { selected }
    var onlyMine: Bool { scope == .mine }
    var conflictGroupCount: Int { ConflictDetector.groups(in: dayEvents).count }

    var dayRows: [EventRowItem] {
        let events = dayEvents
        return events.map { EventRowItem($0, store: store, conflictCount: ConflictDetector.conflicts(with: $0, in: events).count) }
    }

    var emptyDayText: String {
        if scope == .mine { return "Bu gün için planında etkinlik yok." }
        return selected < cal.startOfDay(for: .now) ? "Geçmiş etkinlikler gösterilmez." : "Bu gün etkinlik yok."
    }

    // MARK: Liste

    /// Bitmemiş tüm etkinlikler, en yakından en uzağa; başladıkları güne göre gruplu.
    var dayGroups: [DayGroup] {
        let events = visibleEvents.sorted { $0.startDate < $1.startDate }
        return Dictionary(grouping: events) { cal.startOfDay(for: $0.startDate) }
            .sorted { $0.key < $1.key }
            .map { day, dayEvents in
                DayGroup(id: day, title: Fmt.dayLong.string(from: day), rows: dayEvents.map {
                    EventRowItem($0, store: store, conflictCount: ConflictDetector.conflicts(with: $0, in: events).count)
                })
            }
    }

    // MARK: Eylemler

    func select(_ day: Date) { selected = day }

    func shiftMonth(_ delta: Int) {
        if let m = cal.date(byAdding: .month, value: delta, to: month) { month = m }
    }

    func goToToday() {
        month = cal.startOfMonth(for: .now)
        selected = cal.startOfDay(for: .now)
    }

    func refresh() async { await store.refresh(for: session.currentUser) }
}

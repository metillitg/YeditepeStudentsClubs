import Foundation

struct ClubEvent: Codable, Identifiable, Hashable {
    var id: String
    var clubId: String
    var title: String
    var details: String
    var location: String
    var startDate: Date
    var endDate: Date
    /// Planına ekleyebilecek en fazla öğrenci sayısı; `nil` = sınırsız.
    var capacity: Int?
    /// Kotada kalan yer (sunucu hesaplar); kota yoksa `nil`.
    var remainingCapacity: Int?

    var isFull: Bool { remainingCapacity.map { $0 <= 0 } ?? false }
    /// Bitmiş etkinlik. Devam eden etkinlik geçmiş sayılmaz.
    var isPast: Bool { endDate < Date() }

    /// Yoklamanın etkinlik saatlerinin dışında ne kadar önce/sonra açık kalacağı (saniye). 0 = yalnızca etkinlik sürerken.
    /// Backend'deki `AttendanceService.ATTENDANCE_MARGIN` ile aynı olmalı.
    static let attendanceMargin: TimeInterval = 0

    /// Yoklamanın o an alınıp alınamayacağı. Kural tek yerdedir: ekran ve demo sunucu bunu kullanır.
    enum AttendanceAvailability: Equatable {
        case notStarted(opensAt: Date)
        case open
        case closed
    }

    func attendanceAvailability(at now: Date = Date()) -> AttendanceAvailability {
        let opens = startDate.addingTimeInterval(-Self.attendanceMargin)
        if now < opens { return .notStarted(opensAt: opens) }
        if now > endDate.addingTimeInterval(Self.attendanceMargin) { return .closed }
        return .open
    }

    /// Bitişi başka bir güne sarkıyor mu? Tam gece yarısı biten etkinlik başladığı güne ait sayılır.
    var spansMultipleDays: Bool {
        !Calendar.app.isDate(startDate, inSameDayAs: max(startDate, endDate.addingTimeInterval(-1)))
    }

    static func blank(clubId: String) -> ClubEvent {
        let start = Calendar.current.date(bySettingHour: 18, minute: 0, second: 0, of: Date().addingTimeInterval(86_400)) ?? Date()
        return ClubEvent(id: "", clubId: clubId, title: "", details: "", location: "",
                         startDate: start, endDate: start.addingTimeInterval(7_200))
    }
}

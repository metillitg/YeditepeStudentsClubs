import Foundation

/// Türkçe tarih/saat biçimleri.
enum Fmt {
    private static func make(_ format: String) -> DateFormatter {
        let f = DateFormatter()
        f.locale = Locale(identifier: "tr_TR")
        f.dateFormat = format
        return f
    }
    static let time = make("HH:mm")
    static let dayLong = make("d MMMM, EEEE")
    static let monthYear = make("LLLL yyyy")
    static let dayShort = make("d MMM")
    static let dateTime = make("d MMM, HH:mm")
    static let dateTimeFull = make("dd.MM.yyyy HH:mm")
    static let fileDate = make("yyyy-MM-dd")

    /// Tek günlük etkinlikte yalnızca saatler; birden çok güne yayılıyorsa günlerle birlikte.
    static func range(_ e: ClubEvent) -> String {
        let f = e.spansMultipleDays ? dateTime : time
        return "\(f.string(from: e.startDate)) – \(f.string(from: e.endDate))"
    }
}

enum StudentNumber {
    static let lengthRange = 8...16

    /// Yalnızca rakam, `lengthRange` hane. Backend'deki `StudentNumbers` ile aynı kural.
    static func isValid(_ s: String) -> Bool {
        let t = s.trimmed
        return lengthRange.contains(t.count) && t.allSatisfy(\.isASCII) && t.allSatisfy(\.isNumber)
    }
}

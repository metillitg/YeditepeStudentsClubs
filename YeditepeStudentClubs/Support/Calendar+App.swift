import Foundation

extension Calendar {
    /// Hafta Pazartesi başlar, Türkçe yerel ayar.
    static let app: Calendar = {
        var c = Calendar(identifier: .gregorian)
        c.locale = Locale(identifier: "tr_TR")
        c.firstWeekday = 2
        return c
    }()

    func startOfMonth(for date: Date) -> Date { dateInterval(of: .month, for: date)?.start ?? date }
}

extension Array {
    /// Dizinin başındaki `n` elemanı sona taşır (hafta günü başlıklarını Pazartesi'ye kaydırmak için).
    func rotated(by n: Int) -> [Element] {
        guard !isEmpty else { return self }
        let k = n % count
        return Array(self[k...] + self[..<k])
    }
}

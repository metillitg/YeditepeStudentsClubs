import Foundation

/// Etkinlik zaman çakışması mantığı. Hiçbir kulübe özel değildir; her `ClubEvent` için çalışır.
enum ConflictDetector {
    /// Başlangıç/bitiş yarı açık aralıktır: biri tam bitince diğeri başlıyorsa çakışma sayılmaz.
    static func overlaps(_ a: ClubEvent, _ b: ClubEvent) -> Bool {
        a.id != b.id && a.startDate < b.endDate && b.startDate < a.endDate
    }

    static func conflicts(with event: ClubEvent, in events: [ClubEvent]) -> [ClubEvent] {
        events.filter { overlaps($0, event) }.sorted { $0.startDate < $1.startDate }
    }

    /// Birbirine zincirleme çakışan etkinlikleri kümeler. Yalnızca 2+ elemanlı kümeler döner.
    static func groups(in events: [ClubEvent]) -> [[ClubEvent]] {
        var result: [[ClubEvent]] = []
        var current: [ClubEvent] = []
        var currentEnd = Date.distantPast
        for e in events.sorted(by: { $0.startDate < $1.startDate }) {
            if current.isEmpty || e.startDate < currentEnd {
                current.append(e)
                currentEnd = max(currentEnd, e.endDate)
            } else {
                if current.count > 1 { result.append(current) }
                current = [e]
                currentEnd = e.endDate
            }
        }
        if current.count > 1 { result.append(current) }
        return result
    }

    // MARK: Gün görünümü yerleşimi

    struct TimelineItem: Identifiable {
        let event: ClubEvent
        let column: Int
        let columns: Int
        var id: String { event.id }
    }

    /// Çakışan etkinlikleri yan yana sütunlara dağıtır (takvim uygulamalarındaki gibi).
    static func timelineLayout(_ events: [ClubEvent]) -> [TimelineItem] {
        var items: [TimelineItem] = []
        var cluster: [ClubEvent] = []
        var clusterEnd = Date.distantPast

        func flush() {
            guard !cluster.isEmpty else { return }
            var columnEnds: [Date] = []
            var assigned: [(ClubEvent, Int)] = []
            for e in cluster {
                if let i = columnEnds.firstIndex(where: { $0 <= e.startDate }) {
                    columnEnds[i] = e.endDate
                    assigned.append((e, i))
                } else {
                    columnEnds.append(e.endDate)
                    assigned.append((e, columnEnds.count - 1))
                }
            }
            let total = columnEnds.count
            items += assigned.map { TimelineItem(event: $0.0, column: $0.1, columns: total) }
            cluster = []
        }

        for e in events.sorted(by: { $0.startDate < $1.startDate }) {
            if !cluster.isEmpty && e.startDate >= clusterEnd { flush() }
            clusterEnd = cluster.isEmpty ? e.endDate : max(clusterEnd, e.endDate)
            cluster.append(e)
        }
        flush()
        return items
    }
}

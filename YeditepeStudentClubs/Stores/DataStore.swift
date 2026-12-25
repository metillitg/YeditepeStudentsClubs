import Foundation
import Observation

/// Kulüpler, etkinlikler ve öğrencinin planı için paylaşılan, gözlemlenebilir önbellek (tek doğruluk kaynağı).
/// ViewModel'ler bunu okur/değiştirir; görünümler doğrudan kullanmaz.
@MainActor @Observable
final class DataStore {
    var clubs: [Club] = []
    var events: [ClubEvent] = []
    /// Öğrencinin "Katılacağım" dediği etkinlikler.
    var goingIDs: Set<String> = []
    var isLoading = false
    var errorMessage: String?

    private let api: ClubsAPI
    init(api: ClubsAPI) { self.api = api }

    func reset() {
        clubs = []; events = []; goingIDs = []; errorMessage = nil
    }

    func refresh(for user: AppUser?) async {
        isLoading = true
        defer { isLoading = false }
        do {
            async let c = api.clubs()
            async let e = api.events()
            clubs = try await c
            events = try await e.sorted { $0.startDate < $1.startDate }
            if user?.role == .student { goingIDs = Set(try await api.myPlan()) }
        } catch {
            errorMessage = error.localizedDescription
        }
    }

    /// Etkinlikleri (ve kalan yerleri) sessizce yeniler; başarısız olursa eldeki liste kalır.
    func reloadEvents() async {
        if let fresh = try? await api.events() { events = fresh.sorted { $0.startDate < $1.startDate } }
    }

    // MARK: Sorgular

    func club(_ id: String) -> Club? { clubs.first { $0.id == id } }

    func events(on day: Date, in source: [ClubEvent]? = nil) -> [ClubEvent] {
        let cal = Calendar.app
        let start = cal.startOfDay(for: day)
        let end = cal.date(byAdding: .day, value: 1, to: start)!
        return (source ?? events).filter { $0.startDate < end && $0.endDate > start }
            .sorted { $0.startDate < $1.startDate }
    }

    func events(of clubId: String) -> [ClubEvent] { events.filter { $0.clubId == clubId } }

    var goingEvents: [ClubEvent] { events.filter { goingIDs.contains($0.id) } }

    /// Öğrencinin zaten katılacağı etkinliklerden `event` ile çakışanlar.
    func goingConflicts(with event: ClubEvent) -> [ClubEvent] {
        ConflictDetector.conflicts(with: event, in: goingEvents)
    }

    // MARK: Öğrenci planı

    /// Başarısız olursa (ör. kota dolu) plan eski hâline döner ve hata çağırana iletilir.
    func setGoing(_ event: ClubEvent, _ going: Bool) async throws {
        let before = goingIDs
        if going { goingIDs.insert(event.id) } else { goingIDs.remove(event.id) }
        do {
            try await api.setGoing(eventId: event.id, going: going)
            if before.contains(event.id) != going, let i = events.firstIndex(where: { $0.id == event.id }),
               let left = events[i].remainingCapacity {
                events[i].remainingCapacity = max(0, left + (going ? -1 : 1))
            }
        } catch {
            goingIDs = before
            if event.capacity != nil { await reloadEvents() }   // Kota bu arada dolmuş olabilir.
            throw error
        }
    }

    /// Çakışma çözümü: `event`'i seç, çakışan diğerlerini plandan çıkar.
    /// Önce yeni etkinlik eklenir; kotası doluysa öğrencinin mevcut planı bozulmaz.
    func choose(_ event: ClubEvent, over others: [ClubEvent]) async throws {
        try await setGoing(event, true)
        for other in others where goingIDs.contains(other.id) { try await setGoing(other, false) }
    }

    // MARK: Kulüp işlemleri

    func save(_ event: ClubEvent) async throws {
        let saved = event.id.isEmpty ? try await api.createEvent(event) : try await api.updateEvent(event)
        if let i = events.firstIndex(where: { $0.id == saved.id }) { events[i] = saved } else { events.append(saved) }
        events.sort { $0.startDate < $1.startDate }
    }

    func delete(_ event: ClubEvent) async throws {
        try await api.deleteEvent(id: event.id)
        events.removeAll { $0.id == event.id }
        goingIDs.remove(event.id)
    }

    func save(_ club: Club) async throws {
        let saved = try await api.updateClub(club)
        if let i = clubs.firstIndex(where: { $0.id == saved.id }) { clubs[i] = saved }
    }
}

import Foundation
import Observation

@MainActor @Observable
final class ProfileViewModel {
    /// Planındaki gelecek etkinliklerden bir satır.
    struct PlannedEvent: Identifiable {
        let event: ClubEvent
        let subtitle: String
        var id: String { event.id }
    }

    var showsEditor = false
    var confirmsDelete = false
    private(set) var deleting = false
    private(set) var error: String?

    private let session: SessionViewModel
    private let store: DataStore

    init(session: SessionViewModel, store: DataStore) {
        self.session = session
        self.store = store
    }

    var user: AppUser? { session.currentUser }
    var isStudent: Bool { user?.role == .student }
    /// Kulüp hesabının bağlı olduğu kulüp (sayfası Profil sekmesinde gösterilir).
    var club: Club? { user?.clubId.flatMap { store.club($0) } }
    var iconName: String { isStudent ? "person.crop.circle.fill" : "person.3.fill" }

    var studentNumberText: String? { user?.studentNumber.map { "No: \($0)" } }
    var departmentText: String? { user?.department.flatMap { $0.isEmpty ? nil : $0 } }
    /// Kulüp hesaplarında e-posta gösterilir (öğrencilerde numara zaten var).
    var emailText: String? { user?.role == .club ? user?.email : nil }

    var plannedEvents: [PlannedEvent] {
        store.goingEvents.filter { $0.endDate >= Date() }.map {
            PlannedEvent(event: $0, subtitle: "\(Fmt.dateTime.string(from: $0.startDate)) · \($0.location)")
        }
    }

    var isDemo: Bool { AppConfig.useDemoServices }

    func signOut() { session.signOut() }

    /// Başarılı olursa oturum kapanır ve giriş ekranına dönülür.
    func deleteAccount() async {
        deleting = true; error = nil
        defer { deleting = false }
        do { try await session.deleteAccount() } catch { self.error = error.localizedDescription }
    }
}

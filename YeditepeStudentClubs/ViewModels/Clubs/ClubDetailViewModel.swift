import Foundation
import Observation

/// Kulüp sayfası: açıklama, kaydolma yöntemi, iletişim ve yaklaşan etkinlikler.
@MainActor @Observable
final class ClubDetailViewModel {
    /// Kaydolma düğmesinin yapacağı iş.
    enum JoinAction {
        case none
        case openLink(URL)
        case builtInForm
    }

    private let club: Club
    private let store: DataStore

    init(club: Club, store: DataStore) {
        self.club = club
        self.store = store
    }

    /// Store'daki güncel hâl (kulüp sayfayı düzenlediyse yansır).
    var current: Club { store.club(club.id) ?? club }

    var upcomingRows: [EventRowItem] {
        store.events(of: club.id)
            .filter { $0.endDate >= Date() }
            .sorted { $0.startDate < $1.startDate }
            .map { EventRowItem($0, store: store) }
    }

    var joinAction: JoinAction {
        switch current.joinForm.mode {
        case .none: .none
        case .link: Self.safeURL(current.joinForm.linkURL).map { .openLink($0) } ?? .none
        case .builtIn: .builtInForm
        }
    }

    /// Kaydolma formu şu an açık mı? (Dış bağlantı geçersizse kapalı sayılır.)
    var isJoinOpen: Bool {
        if case .none = joinAction { return false }
        return true
    }

    var joinStatusText: String {
        switch joinAction {
        case .none: "Kaydolma formu kapalı"
        case .openLink: "Kaydolma formu açık · dış bağlantı"
        case .builtInForm: "Kaydolma formu açık · uygulama içi"
        }
    }

    var instagramHandle: String { current.instagram.trimmingCharacters(in: CharacterSet(charactersIn: "@ ")) }
    var instagramURL: URL? { instagramHandle.isEmpty ? nil : URL(string: "https://instagram.com/\(instagramHandle)") }
    var mailURL: URL? { current.contactEmail.isEmpty ? nil : URL(string: "mailto:\(current.contactEmail)") }
    var hasContact: Bool { !instagramHandle.isEmpty || !current.contactEmail.isEmpty }

    /// Yalnızca http(s) bağlantılarını açar.
    static func safeURL(_ s: String) -> URL? {
        guard let url = URL(string: s.trimmed),
              let scheme = url.scheme?.lowercased(), scheme == "http" || scheme == "https" else { return nil }
        return url
    }
}

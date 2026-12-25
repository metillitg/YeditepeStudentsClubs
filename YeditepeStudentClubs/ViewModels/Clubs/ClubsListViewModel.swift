import Foundation
import Observation

@MainActor @Observable
final class ClubsListViewModel {
    var query = ""
    var category: String?

    private let store: DataStore
    private let session: SessionViewModel

    init(store: DataStore, session: SessionViewModel) {
        self.store = store
        self.session = session
    }

    var categories: [String] { Array(Set(store.clubs.map(\.category))).sorted() }

    var filteredClubs: [Club] {
        store.clubs.filter { c in
            (category == nil || c.category == category) &&
            (query.isEmpty || c.name.localizedCaseInsensitiveContains(query) || c.tagline.localizedCaseInsensitiveContains(query))
        }
        .sorted { $0.name.localizedCompare($1.name) == .orderedAscending }
    }

    var isLoadingInitially: Bool { store.isLoading && store.clubs.isEmpty }

    func toggleCategory(_ c: String) { category = (category == c ? nil : c) }

    func refresh() async { await store.refresh(for: session.currentUser) }
}

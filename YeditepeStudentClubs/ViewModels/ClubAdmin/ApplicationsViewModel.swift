import Foundation
import Observation

/// Kulübe gelen uygulama içi başvurular.
@MainActor @Observable
final class ApplicationsViewModel {
    private(set) var items: [ClubApplication] = []
    private(set) var loading = true
    private(set) var error: String?
    /// Silme onayı bekleyen başvuru.
    var pendingDelete: ClubApplication?
    /// Cevapları açık gösterilen başvurular.
    private(set) var expanded: Set<String> = []

    private let clubId: String
    private let api: ClubsAPI
    private let store: DataStore

    init(clubId: String, api: ClubsAPI, store: DataStore) {
        self.clubId = clubId
        self.api = api
        self.store = store
    }

    var usesExternalForm: Bool { store.club(clubId)?.joinForm.mode == .link }
    var sectionTitle: String { "Başvurular (\(items.count))" }

    func subtitle(_ a: ClubApplication) -> String { "\(a.studentNumber) · \(Fmt.dateTime.string(from: a.submittedAt))" }

    /// Paylaşım menüsüne verilecek CSV; başvuru yoksa `nil` (düğme gizlenir).
    var exportFile: CSVFile? {
        guard !items.isEmpty else { return nil }
        let questions = store.club(clubId)?.joinForm.fields.map(\.label) ?? []
        return CSVFile(fileName: "basvurular-\(Fmt.fileDate.string(from: Date())).csv",
                       content: ApplicationsExport.csv(applications: items, formQuestions: questions))
    }

    func isExpanded(_ a: ClubApplication) -> Bool { expanded.contains(a.id) }

    func toggle(_ a: ClubApplication) {
        if expanded.contains(a.id) { expanded.remove(a.id) } else { expanded.insert(a.id) }
    }

    var deleteDialogIsPresented: Bool {
        get { pendingDelete != nil }
        set { if !newValue { pendingDelete = nil } }
    }

    func delete(_ application: ClubApplication) async {
        do {
            try await api.deleteApplication(clubId: clubId, applicationId: application.id)
            items.removeAll { $0.id == application.id }
            expanded.remove(application.id)
            error = nil
        } catch { self.error = error.localizedDescription }
    }

    func load() async {
        do { items = try await api.applications(clubId: clubId); error = nil }
        catch { self.error = error.localizedDescription }
        loading = false
    }
}

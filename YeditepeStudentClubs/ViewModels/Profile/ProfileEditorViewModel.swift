import Foundation
import Observation

/// Öğrencinin numara, ad ve bölüm bilgisini düzeltmesi.
@MainActor @Observable
final class ProfileEditorViewModel {
    var number: String
    var fullName: String
    var department: String
    private(set) var busy = false
    private(set) var error: String?

    private let session: SessionViewModel

    init(session: SessionViewModel) {
        self.session = session
        let user = session.currentUser
        number = user?.studentNumber ?? ""
        fullName = user?.fullName ?? ""
        department = user?.department ?? ""
    }

    var canSave: Bool { !busy && !fullName.trimmed.isEmpty && StudentNumber.isValid(number) }

    /// Başarılıysa `true` döner (görünüm kapanır).
    func save() async -> Bool {
        busy = true; error = nil
        defer { busy = false }
        do {
            try await session.updateProfile(number: number.trimmed, fullName: fullName.trimmed, department: department.trimmed)
            return true
        } catch { self.error = error.localizedDescription; return false }
    }
}

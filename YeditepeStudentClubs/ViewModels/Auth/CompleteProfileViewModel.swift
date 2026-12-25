import Foundation
import Observation

/// Firebase hesabı olup MongoDB profili olmayan öğrencinin profil tamamlama ekranı.
@MainActor @Observable
final class CompleteProfileViewModel {
    let email: String
    var number: String
    var fullName: String
    var department: String
    private(set) var busy = false
    private(set) var message: String?

    private let session: SessionViewModel

    init(email: String, draft: SessionViewModel.ProfileDraft, session: SessionViewModel) {
        self.email = email
        number = draft.number
        fullName = draft.fullName
        department = draft.department
        message = draft.message
        self.session = session
    }

    var canSubmit: Bool { !busy && !fullName.trimmed.isEmpty && StudentNumber.isValid(number) }

    func submit() async {
        busy = true; message = nil
        defer { busy = false }
        do { try await session.completeProfile(number: number.trimmed, fullName: fullName.trimmed, department: department.trimmed) }
        catch { message = error.localizedDescription }
    }

    func signOut() { session.signOut() }
}

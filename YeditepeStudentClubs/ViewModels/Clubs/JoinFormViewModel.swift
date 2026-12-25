import Foundation
import Observation

/// Uygulama içi kulüp başvuru formu.
@MainActor @Observable
final class JoinFormViewModel {
    let club: Club
    var values: [String: String] = [:]
    /// Öğrencinin bu kulübe daha önce gönderdiği başvuru.
    private(set) var previous: ClubApplication?
    /// Önceki başvuru sorgulanmadan gönderime izin verilmez; aksi hâlde eskisi uyarısız değişir.
    private(set) var checkedPrevious = false
    private(set) var busy = false
    private(set) var error: String?
    var submitted = false

    private let api: ClubsAPI
    private let session: SessionViewModel

    init(club: Club, api: ClubsAPI, session: SessionViewModel) {
        self.club = club
        self.api = api
        self.session = session
    }

    var applicantName: String? { session.currentUser?.fullName }
    var applicantNumber: String { session.currentUser?.studentNumber ?? "-" }
    var title: String { "\(club.name) Başvurusu" }

    var missingRequired: Bool {
        club.joinForm.fields.contains { $0.isRequired && (values[$0.id] ?? "").trimmed.isEmpty }
    }

    var canSubmit: Bool { checkedPrevious && !busy && !missingRequired }

    var submitTitle: String { previous == nil ? "Başvuruyu Gönder" : "Başvuruyu Güncelle" }
    var previousText: String? {
        previous.map { "\(Fmt.dateTime.string(from: $0.submittedAt)) tarihinde başvurdun. Yeniden gönderirsen önceki cevaplarının yerine geçer." }
    }

    func label(for field: JoinFormField) -> String { field.label + (field.isRequired ? " *" : "") }

    /// Önceki başvuruyu getirir ve cevaplarını forma doldurur.
    func loadPrevious() async {
        guard !checkedPrevious else { return }
        error = nil
        do {
            previous = try await api.myApplication(clubId: club.id)
            for answer in previous?.answers ?? [] {
                if let id = answer.fieldId, values[id] == nil { values[id] = answer.value }
            }
            checkedPrevious = true
        } catch { self.error = error.localizedDescription }
    }

    func submit() async {
        busy = true; error = nil
        defer { busy = false }
        let answers = club.joinForm.fields.map {
            AnswerInput(fieldId: $0.id, value: (values[$0.id] ?? "").trimmedLines)
        }
        do { try await api.submitApplication(clubId: club.id, answers: answers); submitted = true }
        catch { self.error = error.localizedDescription }
    }
}

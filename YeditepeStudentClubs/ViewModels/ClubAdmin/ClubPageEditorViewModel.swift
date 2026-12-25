import Foundation
import Observation

/// Kulüp sayfası editörü: temel bilgiler, görünüm, iletişim ve kaydolma formu.
@MainActor @Observable
final class ClubPageEditorViewModel {
    /// `nil` = kulüp store'da bulunamadı.
    var draft: Club?
    private(set) var busy = false
    private(set) var message: String?
    private(set) var messageOK = false

    let palette = ["#2F5BEA", "#8E44AD", "#E84393", "#F39C12", "#27AE60", "#C0392B", "#16A085", "#34495E"]
    let symbols = ["laptopcomputer", "camera.fill", "music.note", "lightbulb.fill", "figure.hiking", "theatermasks.fill",
                   "briefcase.fill", "sportscourt.fill", "book.fill", "paintbrush.fill", "gamecontroller.fill", "leaf.fill",
                   "globe.europe.africa.fill", "heart.fill", "star.fill", "flask.fill"]

    private let clubId: String
    private let store: DataStore

    init(clubId: String, store: DataStore) {
        self.clubId = clubId
        self.store = store
        self.draft = store.club(clubId)
    }

    var canSave: Bool { !busy && !(draft?.name.trimmed.isEmpty ?? true) }

    var joinFormFooter: String {
        switch draft?.joinForm.mode ?? .none {
        case .none: "Öğrencilere form gösterilmez."
        case .link: "Öğrenciler “Kaydolma formunu aç” düğmesiyle bu bağlantıya yönlendirilir."
        case .builtIn: "Öğrenci adı ve numarası otomatik eklenir. Başvuruları “Başvurular” sekmesinde görürsün."
        }
    }

    /// Veri sonradan geldiyse (yenileme) taslağı doldurur.
    func loadIfNeeded() { if draft == nil { draft = store.club(clubId) } }

    func addQuestion() { draft?.joinForm.fields.append(JoinFormField(label: "")) }

    func save() async {
        guard var club = draft else { return }

        if club.joinForm.mode == .link {
            guard ClubDetailViewModel.safeURL(club.joinForm.linkURL) != nil else {
                show("Form bağlantısı http:// veya https:// ile başlamalı.", ok: false); return
            }
        }
        if club.joinForm.mode == .builtIn {
            club.joinForm.fields.removeAll { $0.label.trimmed.isEmpty }
            draft = club   // soru zorunluluğu yok: soru eklenmemişse öğrenci yalnızca adı ve numarasıyla başvurur
        }

        busy = true; message = nil
        defer { busy = false }
        do { try await store.save(club); show("Kulüp sayfası güncellendi.", ok: true) }
        catch { show(error.localizedDescription, ok: false) }
    }

    private func show(_ text: String, ok: Bool) { message = text; messageOK = ok }
}

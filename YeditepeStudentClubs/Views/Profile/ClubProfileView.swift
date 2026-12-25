import SwiftUI

/// Kulüp hesabının Profil sekmesi: öğrencilerin gördüğü kulüp sayfası + hesap bilgileri.
/// Kulüp sayfası düzenlendiğinde (Kulüp Sayfam sekmesi) burası da aynı şekilde güncellenir.
struct ClubProfileView: View {
    @State private var page: ClubDetailViewModel
    let profile: ProfileViewModel

    init(page: ClubDetailViewModel, profile: ProfileViewModel) {
        _page = State(initialValue: page)
        self.profile = profile
    }

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 24) {
                Label("Öğrencilerin gördüğü kulüp sayfan", systemImage: "eye")
                    .font(.footnote).foregroundStyle(.secondary)

                ClubPageContent(viewModel: page, showsJoin: false)

                Divider()

                VStack(alignment: .leading, spacing: 12) {
                    Text("Hesap").font(.headline)
                    Card {
                        VStack(alignment: .leading, spacing: 10) {
                            if let email = profile.emailText { Label(email, systemImage: "envelope.fill") }
                            Label("Kulüp hesabı", systemImage: "person.3.fill")
                        }
                        .font(.subheadline)
                    }
                    Button("Çıkış Yap", role: .destructive) { profile.signOut() }
                        .buttonStyle(.bordered).controlSize(.large)
                    if profile.isDemo {
                        Label("Demo modu: veriler kalıcı değildir.", systemImage: "wand.and.stars")
                            .font(.footnote).foregroundStyle(.secondary)
                    }
                }
            }
            .padding(16)
        }
    }
}

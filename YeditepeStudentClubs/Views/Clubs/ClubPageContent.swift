import SwiftUI

/// Kulüp sayfasının içeriği: başlık, hakkında, kaydolma, iletişim, yaklaşan etkinlikler.
/// Öğrencilerin gördüğü kulüp sayfası (`ClubDetailView`) ve kulüp hesabının Profil sekmesi aynı bileşeni kullanır,
/// böylece kulüp sayfasını düzenleyince iki yer de aynı görünür.
struct ClubPageContent: View {
    let viewModel: ClubDetailViewModel
    /// Kulübün kendi sayfasında kaydolma düğmesi anlamsızdır.
    var showsJoin = true

    @Environment(AppContainer.self) private var container
    @Environment(\.openURL) private var openURL

    var body: some View {
        let club = viewModel.current
        VStack(alignment: .leading, spacing: 20) {
            HStack(spacing: 14) {
                ClubAvatar(club: club, size: 72)
                VStack(alignment: .leading, spacing: 4) {
                    Text(club.name).font(.title2.bold())
                    Text(club.tagline).foregroundStyle(.secondary)
                    Text("\(club.kind.title) · \(club.category)").font(.caption.bold()).foregroundStyle(club.color)
                }
            }

            if !club.about.isEmpty {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Hakkında").font(.headline)
                    Text(club.about)
                }
            }

            joinStatusBadge
            if showsJoin { joinSection(club) }
            contactSection

            VStack(alignment: .leading, spacing: 10) {
                Text("Yaklaşan Etkinlikler").font(.headline)
                let rows = viewModel.upcomingRows
                if rows.isEmpty {
                    Text("Planlanmış etkinlik yok.").foregroundStyle(.secondary).font(.subheadline)
                } else {
                    ForEach(rows) { row in
                        NavigationLink(value: row.event) { EventRow(item: row) }.buttonStyle(.plain)
                    }
                }
            }
        }
    }

    // MARK: Kaydolma

    /// "Kaydolma formu açık / kapalı" durum etiketi.
    private var joinStatusBadge: some View {
        let open = viewModel.isJoinOpen
        return Label(viewModel.joinStatusText, systemImage: open ? "checkmark.circle.fill" : "xmark.circle.fill")
            .font(.caption.bold())
            .padding(.horizontal, 10).padding(.vertical, 5)
            .background((open ? Color.green : Color.gray).opacity(0.15), in: Capsule())
            .foregroundStyle(open ? Color.green : Color.secondary)
    }

    @ViewBuilder private func joinSection(_ club: Club) -> some View {
        switch viewModel.joinAction {
        case .none:
            EmptyView()
        case .openLink(let url):
            Button { openURL(url) } label: {
                Label("Kaydolma formunu aç", systemImage: "arrow.up.right.square").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
        case .builtInForm:
            NavigationLink {
                JoinFormView(viewModel: container.makeJoinFormViewModel(club: club))
            } label: {
                Label("Kulübe kaydol", systemImage: "square.and.pencil").frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
        }
    }

    @ViewBuilder private var contactSection: some View {
        if viewModel.hasContact {
            Card {
                VStack(alignment: .leading, spacing: 10) {
                    if let url = viewModel.instagramURL {
                        Button { openURL(url) } label: { Label("@\(viewModel.instagramHandle)", systemImage: "camera") }
                    }
                    if let url = viewModel.mailURL {
                        Button { openURL(url) } label: { Label(viewModel.current.contactEmail, systemImage: "envelope") }
                    }
                }
                .font(.subheadline)
            }
        }
    }
}

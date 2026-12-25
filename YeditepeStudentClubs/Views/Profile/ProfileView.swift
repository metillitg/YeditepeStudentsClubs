import SwiftUI

struct ProfileView: View {
    @State private var viewModel: ProfileViewModel
    @Environment(AppContainer.self) private var container

    init(viewModel: ProfileViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        Group {
            if viewModel.user?.role == .club, let club = viewModel.club {
                ClubProfileView(page: container.makeClubDetailViewModel(club: club), profile: viewModel)
            } else {
                accountList
            }
        }
        .navigationTitle("Profil")
        .sheet(isPresented: $viewModel.showsEditor) { ProfileEditorView(viewModel: container.makeProfileEditorViewModel()) }
    }

    /// Öğrenci hesabı (ve kulüp bilgisi yüklenemediğinde kulüp hesabı) için profil listesi.
    private var accountList: some View {
        List {
            if let user = viewModel.user {
                Section {
                    HStack(spacing: 14) {
                        Image(systemName: viewModel.iconName)
                            .font(.system(size: 44)).foregroundStyle(Color.accentColor)
                        VStack(alignment: .leading, spacing: 3) {
                            Text(user.fullName).font(.headline)
                            if let n = viewModel.studentNumberText { Text(n).font(.subheadline).foregroundStyle(.secondary) }
                            if let d = viewModel.departmentText { Text(d).font(.subheadline).foregroundStyle(.secondary) }
                            if let e = viewModel.emailText { Text(e).font(.subheadline).foregroundStyle(.secondary) }
                        }
                    }
                    .padding(.vertical, 4)
                    if viewModel.isStudent {
                        Button("Profili düzenle") { viewModel.showsEditor = true }
                    }
                }

                if viewModel.isStudent {
                    Section("Katılacağım Etkinlikler") {
                        let planned = viewModel.plannedEvents
                        if planned.isEmpty {
                            Text("Henüz plana eklediğin etkinlik yok.").foregroundStyle(.secondary)
                        } else {
                            ForEach(planned) { item in
                                NavigationLink(value: item.event) {
                                    VStack(alignment: .leading, spacing: 2) {
                                        Text(item.event.title).font(.subheadline.weight(.semibold))
                                        Text(item.subtitle).font(.caption).foregroundStyle(.secondary)
                                    }
                                }
                            }
                        }
                    }
                }
            }

            Section {
                Button("Çıkış Yap", role: .destructive) { viewModel.signOut() }
            }

            // Kulüp hesaplarını yönetici açar ve kapatır.
            if viewModel.isStudent {
                if let error = viewModel.error { BannerSection(message: error) }
                Section {
                    Button(role: .destructive) { viewModel.confirmsDelete = true } label: {
                        HStack { Text("Hesabımı Sil"); if viewModel.deleting { Spacer(); ProgressView() } }
                    }
                    .disabled(viewModel.deleting)
                    .confirmationDialog("Hesabın silinsin mi?", isPresented: $viewModel.confirmsDelete, titleVisibility: .visible) {
                        Button("Hesabımı kalıcı olarak sil", role: .destructive) { Task { await viewModel.deleteAccount() } }
                    } message: {
                        Text("Profilin, planın, kulüp başvuruların ve QR ile verdiğin yoklamalar silinir. Bu işlem geri alınamaz.")
                    }
                }
            }

            if viewModel.isDemo {
                Section { Label("Demo modu: veriler kalıcı değildir.", systemImage: "wand.and.stars").font(.footnote).foregroundStyle(.secondary) }
            }
        }
    }
}

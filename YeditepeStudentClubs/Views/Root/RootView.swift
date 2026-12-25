import SwiftUI

/// Oturum aşamasına göre ekran seçer.
struct RootView: View {
    let session: SessionViewModel
    @Environment(AppContainer.self) private var container

    var body: some View {
        switch session.phase {
        case .launching:
            ProgressView("Yükleniyor…")
        case .signedOut:
            AuthView(viewModel: container.makeAuthViewModel())
        case .needsVerification(let email):
            VerifyEmailView(viewModel: container.makeVerifyEmailViewModel(email: email))
        case .needsProfile(let email, let draft):
            CompleteProfileView(viewModel: container.makeCompleteProfileViewModel(email: email, draft: draft))
        case .signedIn(let user):
            if user.role == .student {
                StudentTabs()
            } else {
                ClubTabs(user: user)
            }
        }
    }
}

struct StudentTabs: View {
    @Environment(AppContainer.self) private var container

    var body: some View {
        TabView {
            NavigationStack { CalendarScreen(viewModel: container.makeCalendarViewModel()).appDestinations() }
                .tabItem { Label("Takvim", systemImage: "calendar") }
            NavigationStack { ClubsListView(viewModel: container.makeClubsListViewModel()).appDestinations() }
                .tabItem { Label("Kulüpler", systemImage: "person.3.fill") }
            NavigationStack { QRHubView() }
                .tabItem { Label("QR", systemImage: "qrcode") }
            NavigationStack { ProfileView(viewModel: container.makeProfileViewModel()).appDestinations() }
                .tabItem { Label("Profil", systemImage: "person.crop.circle") }
        }
    }
}

struct ClubTabs: View {
    let user: AppUser
    @Environment(AppContainer.self) private var container

    var body: some View {
        if let clubId = user.clubId {
            TabView {
                NavigationStack { ClubEventsView(viewModel: container.makeClubEventsViewModel(clubId: clubId)).appDestinations() }
                    .tabItem { Label("Etkinlikler", systemImage: "calendar.badge.plus") }
                NavigationStack { ClubPageEditorView(viewModel: container.makeClubPageEditorViewModel(clubId: clubId)) }
                    .tabItem { Label("Kulüp Sayfam", systemImage: "square.and.pencil") }
                NavigationStack { ApplicationsView(viewModel: container.makeApplicationsViewModel(clubId: clubId)) }
                    .tabItem { Label("Başvurular", systemImage: "tray.full") }
                NavigationStack { ProfileView(viewModel: container.makeProfileViewModel()).appDestinations() }
                    .tabItem { Label("Profil", systemImage: "person.crop.circle") }
            }
        } else {
            ContentUnavailableView("Kulüp bağlı değil",
                                   systemImage: "exclamationmark.triangle",
                                   description: Text("Bu hesap bir kulübe bağlanmamış. Yönetici ile iletişime geçin."))
        }
    }
}

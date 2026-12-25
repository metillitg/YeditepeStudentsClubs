import SwiftUI

/// Kulüp ve etkinlik detay sayfalarına gitmek için tüm `NavigationStack` köklerinde kullanılır.
/// Hedef görünümlerin ViewModel'lerini `AppContainer`'dan üretir.
private struct AppDestinations: ViewModifier {
    @Environment(AppContainer.self) private var container

    func body(content: Content) -> some View {
        content
            .navigationDestination(for: Club.self) { ClubDetailView(viewModel: container.makeClubDetailViewModel(club: $0)) }
            .navigationDestination(for: ClubEvent.self) { EventDetailView(viewModel: container.makeEventDetailViewModel(event: $0)) }
    }
}

extension View {
    func appDestinations() -> some View { modifier(AppDestinations()) }
}

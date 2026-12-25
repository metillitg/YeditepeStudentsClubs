import SwiftUI

@main
struct YeditepeStudentClubsApp: App {
    @State private var container = AppContainer()

    var body: some Scene {
        WindowGroup {
            RootView(session: container.session)
                .environment(container)
                .environment(\.locale, Locale(identifier: "tr_TR"))
                .task { await container.session.bootstrap() }
        }
    }
}

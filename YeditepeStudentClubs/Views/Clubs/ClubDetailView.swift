import SwiftUI

/// Öğrencinin gördüğü kulüp sayfası.
struct ClubDetailView: View {
    @State private var viewModel: ClubDetailViewModel

    init(viewModel: ClubDetailViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        ScrollView {
            ClubPageContent(viewModel: viewModel)
                .padding(16)
        }
        .navigationTitle(viewModel.current.name)
        .navigationBarTitleDisplayMode(.inline)
    }
}

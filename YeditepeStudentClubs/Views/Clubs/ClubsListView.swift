import SwiftUI

struct ClubsListView: View {
    @State private var viewModel: ClubsListViewModel

    init(viewModel: ClubsListViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        let clubs = viewModel.filteredClubs
        List {
            if !viewModel.categories.isEmpty {
                Section {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack {
                            ChipButton(title: "Tümü", selected: viewModel.category == nil) { viewModel.category = nil }
                            ForEach(viewModel.categories, id: \.self) { c in
                                ChipButton(title: c, selected: viewModel.category == c) { viewModel.toggleCategory(c) }
                            }
                        }
                    }
                    .listRowInsets(EdgeInsets(top: 4, leading: 16, bottom: 4, trailing: 16))
                }
                .listRowBackground(Color.clear)
            }

            Section {
                ForEach(clubs) { club in
                    NavigationLink(value: club) {
                        HStack(spacing: 12) {
                            ClubAvatar(club: club, size: 52)
                            VStack(alignment: .leading, spacing: 3) {
                                Text(club.name).font(.headline)
                                Text(club.tagline).font(.subheadline).foregroundStyle(.secondary).lineLimit(1)
                                HStack(spacing: 6) {
                                    Text(club.category)
                                    if club.kind != .club { Text("· \(club.kind.title)") }
                                }
                                .font(.caption).foregroundStyle(club.color)
                            }
                        }
                        .padding(.vertical, 4)
                    }
                }
            }
        }
        .listStyle(.insetGrouped)
        .navigationTitle("Kulüpler")
        .searchable(text: $viewModel.query, prompt: "Kulüp ara")
        .refreshable { await viewModel.refresh() }
        .overlay {
            if viewModel.isLoadingInitially { ProgressView() }
            else if clubs.isEmpty { ContentUnavailableView.search }
        }
    }
}

import SwiftUI

struct ClubEventsView: View {
    @State private var viewModel: ClubEventsViewModel
    @Environment(AppContainer.self) private var container

    init(viewModel: ClubEventsViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        let upcoming = viewModel.upcoming
        let past = viewModel.past
        List {
            if let error = viewModel.error { Section { ErrorBanner(message: error) } }
            Section("Yaklaşan") {
                if upcoming.isEmpty { Text("Planlanmış etkinlik yok. Sağ üstteki + ile ekle.").foregroundStyle(.secondary) }
                ForEach(upcoming) { row($0) }
            }
            if !past.isEmpty {
                Section("Geçmiş") { ForEach(past) { row($0) } }
            }
        }
        .navigationTitle("Etkinliklerim")
        .toolbar {
            ToolbarItem(placement: .topBarTrailing) {
                Button { viewModel.addEvent() } label: { Image(systemName: "plus") }
                    .accessibilityLabel("Etkinlik ekle")
            }
        }
        .task { await viewModel.loadGoingCounts() }
        .refreshable { await viewModel.refresh() }
        .sheet(item: $viewModel.editing) { EventEditorView(viewModel: container.makeEventEditorViewModel(event: $0)) }
        .confirmationDialog("Etkinlik silinsin mi?", isPresented: $viewModel.deleteDialogIsPresented,
                            titleVisibility: .visible, presenting: viewModel.pendingDelete) { e in
            Button("“\(e.title)” etkinliğini sil", role: .destructive) { Task { await viewModel.delete(e) } }
        } message: { _ in Text("Yoklama kayıtları da silinir. Bu işlem geri alınamaz.") }
    }

    private func row(_ item: ClubEventsViewModel.Item) -> some View {
        NavigationLink(value: item.event) {
            VStack(alignment: .leading, spacing: 3) {
                Text(item.event.title).font(.subheadline.weight(.semibold))
                Text(item.subtitle).font(.caption).foregroundStyle(.secondary)
                if let text = item.goingText {
                    Label(text, systemImage: "person.2.fill").font(.caption).foregroundStyle(.secondary)
                }
                if item.clashCount > 0 {
                    Label("\(item.clashCount) etkinlikle çakışıyor", systemImage: "exclamationmark.triangle.fill")
                        .font(.caption).foregroundStyle(.orange)
                }
            }
        }
        .swipeActions {
            Button { viewModel.pendingDelete = item.event } label: { Label("Sil", systemImage: "trash") }.tint(.red)
            Button { viewModel.editing = item.event } label: { Label("Düzenle", systemImage: "pencil") }.tint(.accentColor)
        }
    }
}

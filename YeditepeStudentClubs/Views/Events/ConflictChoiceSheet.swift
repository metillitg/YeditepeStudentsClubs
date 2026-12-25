import SwiftUI

/// Öğrenci zaten planında olan bir etkinlikle çakışan etkinliğe katılmak isteyince açılır.
struct ConflictChoiceSheet: View {
    @State private var viewModel: ConflictChoiceViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ConflictChoiceViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    Text("Bu etkinlik planındaki başka bir etkinlikle aynı saatte. Hangisine gitmek istersin?")
                        .foregroundStyle(.secondary)

                    Text("Yeni seçim").font(.footnote.bold()).foregroundStyle(.secondary)
                    EventRow(item: viewModel.newRow)

                    Text("Planındaki çakışan").font(.footnote.bold()).foregroundStyle(.secondary)
                    ForEach(viewModel.clashRows) { EventRow(item: $0) }

                    if let error = viewModel.error { ErrorBanner(message: error) }

                    VStack(spacing: 10) {
                        Button {
                            Task { if await viewModel.replaceClashes() { dismiss() } }
                        } label: { Text("Bunu seç, diğerini çıkar").frame(maxWidth: .infinity) }
                            .buttonStyle(.borderedProminent)

                        Button {
                            Task { if await viewModel.keepBoth() { dismiss() } }
                        } label: { Text("İkisini de planımda tut").frame(maxWidth: .infinity) }
                            .buttonStyle(.bordered)

                        Button("Vazgeç", role: .cancel) { dismiss() }
                    }
                    .controlSize(.large)
                    .padding(.top, 8)
                }
                .padding(16)
            }
            .navigationTitle("Zaman çakışması")
            .navigationBarTitleDisplayMode(.inline)
        }
        .presentationDetents([.medium, .large])
    }
}

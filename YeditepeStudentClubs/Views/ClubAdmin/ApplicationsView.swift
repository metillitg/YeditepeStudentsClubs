import SwiftUI

/// Kulübe gelen uygulama içi başvurular.
struct ApplicationsView: View {
    @State private var viewModel: ApplicationsViewModel

    init(viewModel: ApplicationsViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        List {
            if let error = viewModel.error { BannerSection(message: error) }
            if viewModel.usesExternalForm {
                Section { Label("Kulüp sayfan dış bağlantı kullanıyor; başvurular o formda toplanır.", systemImage: "info.circle").font(.footnote) }
            }
            Section(viewModel.sectionTitle) {
                if viewModel.loading { ProgressView() }
                else if viewModel.items.isEmpty { Text("Henüz başvuru yok.").foregroundStyle(.secondary) }
                ForEach(viewModel.items) { a in
                    applicationRow(a)
                        // Tek satır: silme yalnızca başvurunun kendisine uygulanır, cevaplara değil.
                        // `role: .destructive` KULLANMA: iOS satırı hemen görsel olarak siler, onay sonrası gerçek silme çöker.
                        .swipeActions {
                            Button { viewModel.pendingDelete = a } label: { Label("Sil", systemImage: "trash") }.tint(.red)
                        }
                }
            }
        }
        .navigationTitle("Başvurular")
        .toolbar {
            if let file = viewModel.exportFile {
                ToolbarItem(placement: .topBarTrailing) {
                    ShareLink(item: file, preview: SharePreview(file.fileName)) {
                        Label("CSV olarak dışa aktar", systemImage: "square.and.arrow.up")
                    }
                }
            }
        }
        .task { await viewModel.load() }
        .refreshable { await viewModel.load() }
        .confirmationDialog("Başvuru silinsin mi?", isPresented: $viewModel.deleteDialogIsPresented,
                            titleVisibility: .visible, presenting: viewModel.pendingDelete) { a in
            Button("\(a.studentName) başvurusunu sil", role: .destructive) { Task { await viewModel.delete(a) } }
        } message: { _ in Text("Bu işlem geri alınamaz. Öğrenci isterse yeniden başvurabilir.") }
    }

    /// Başvuru + (açıksa) cevapları tek bir liste satırında.
    private func applicationRow(_ a: ClubApplication) -> some View {
        let open = viewModel.isExpanded(a)
        return VStack(alignment: .leading, spacing: 10) {
            Button { withAnimation { viewModel.toggle(a) } } label: {
                HStack {
                    VStack(alignment: .leading, spacing: 2) {
                        Text(a.studentName).font(.subheadline.weight(.semibold))
                        Text(viewModel.subtitle(a)).font(.caption).foregroundStyle(.secondary)
                    }
                    Spacer()
                    Image(systemName: "chevron.right").font(.caption.bold()).foregroundStyle(.secondary)
                        .rotationEffect(.degrees(open ? 90 : 0))
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)

            if open {
                ForEach(Array(a.answers.enumerated()), id: \.offset) { _, ans in
                    VStack(alignment: .leading, spacing: 2) {
                        Text(ans.label).font(.caption).foregroundStyle(.secondary)
                        Text(ans.value.isEmpty ? "—" : ans.value)
                    }
                }
            }
        }
    }
}

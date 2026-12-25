import SwiftUI

/// Uygulama içi kulüp başvuru formu.
struct JoinFormView: View {
    @State private var viewModel: JoinFormViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: JoinFormViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        Form {
            if let name = viewModel.applicantName {
                Section("Başvuran") {
                    LabeledContent("Ad Soyad", value: name)
                    LabeledContent("Öğrenci No", value: viewModel.applicantNumber)
                }
            }
            if let text = viewModel.previousText {
                Section { Label(text, systemImage: "info.circle").font(.footnote) }
            }
            // Kulüp soru eklememiş olabilir; o zaman yalnızca başvuran bilgisi gösterilir.
            if !viewModel.club.joinForm.fields.isEmpty {
                Section("Sorular") {
                    ForEach(viewModel.club.joinForm.fields) { f in
                        VStack(alignment: .leading, spacing: 4) {
                            Text(viewModel.label(for: f)).font(.subheadline)
                            TextField("Cevabın",
                                      text: Binding(get: { viewModel.values[f.id] ?? "" }, set: { viewModel.values[f.id] = $0 }),
                                      axis: .vertical)
                                .lineLimit(1...5)
                        }
                    }
                }
            }
            if let error = viewModel.error {
                BannerSection(message: error)
                if !viewModel.checkedPrevious {
                    Button("Tekrar dene") { Task { await viewModel.loadPrevious() } }
                }
            }
            Section {
                Button { Task { await viewModel.submit() } } label: {
                    HStack { if viewModel.busy { ProgressView() }; Text(viewModel.submitTitle).bold() }.frame(maxWidth: .infinity)
                }
                .disabled(!viewModel.canSubmit)
            }
        }
        .task { await viewModel.loadPrevious() }
        .navigationTitle(viewModel.title)
        .navigationBarTitleDisplayMode(.inline)
        .alert("Başvurun alındı", isPresented: $viewModel.submitted) {
            Button("Tamam") { dismiss() }
        } message: { Text("Kulüp yönetimi başvurunu inceleyecek.") }
    }
}

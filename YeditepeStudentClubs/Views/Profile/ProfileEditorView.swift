import SwiftUI

struct ProfileEditorView: View {
    @State private var viewModel: ProfileEditorViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ProfileEditorViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    LabeledContent("Öğrenci No") {
                        TextField("Öğrenci numarası", text: $viewModel.number).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Ad Soyad") {
                        TextField("Ad Soyad", text: $viewModel.fullName).textContentType(.name).multilineTextAlignment(.trailing)
                    }
                    LabeledContent("Bölüm") {
                        TextField("Bölüm", text: $viewModel.department).multilineTextAlignment(.trailing)
                    }
                } footer: {
                    Text("QR ile verdiğin yoklamalar ve kulüp başvuruların da yeni bilgilerle güncellenir.")
                }
                if let error = viewModel.error { BannerSection(message: error) }
            }
            .navigationTitle("Profili Düzenle")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { Task { if await viewModel.save() { dismiss() } } }.disabled(!viewModel.canSave)
                }
            }
        }
    }
}

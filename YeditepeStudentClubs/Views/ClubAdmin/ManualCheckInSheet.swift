import SwiftUI

/// Öğrenci numarasını elle girerek yoklamaya ekleme.
struct ManualCheckInSheet: View {
    @State private var viewModel: ManualCheckInViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: ManualCheckInViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Öğrenci numarası") {
                    TextField("Örn. 20210001", text: $viewModel.number).keyboardType(.numberPad)
                }
                if let result = viewModel.result {
                    BannerSection(message: result.text, isSuccess: result.ok)
                }
                Section {
                    Button { Task { await viewModel.add() } } label: {
                        HStack { if viewModel.busy { ProgressView() }; Text("Yoklamaya Ekle").bold() }.frame(maxWidth: .infinity)
                    }
                    .disabled(!viewModel.canAdd)
                }
            }
            .navigationTitle("Manuel Kayıt")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
        .presentationDetents([.medium])
    }
}

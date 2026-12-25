import SwiftUI

struct CompleteProfileView: View {
    @State private var viewModel: CompleteProfileViewModel

    init(viewModel: CompleteProfileViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        VStack(spacing: 16) {
            Text("Profilini tamamla").font(.title2.bold())
            Text(viewModel.email).font(.subheadline).foregroundStyle(.secondary)
            TextField("Öğrenci numarası", text: $viewModel.number).textFieldStyle(.roundedBorder).keyboardType(.numberPad)
            TextField("Ad Soyad", text: $viewModel.fullName).textFieldStyle(.roundedBorder).textContentType(.name)
            TextField("Bölüm", text: $viewModel.department).textFieldStyle(.roundedBorder)
            if let message = viewModel.message { ErrorBanner(message: message) }
            Button { Task { await viewModel.submit() } } label: {
                Text("Devam").bold().frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large)
            .disabled(!viewModel.canSubmit)
            Button("Çıkış yap", role: .destructive) { viewModel.signOut() }
        }
        .padding(24)
    }
}

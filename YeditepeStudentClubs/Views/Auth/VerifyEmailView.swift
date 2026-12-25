import SwiftUI

struct VerifyEmailView: View {
    @State private var viewModel: VerifyEmailViewModel

    init(viewModel: VerifyEmailViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        VStack(spacing: 18) {
            Image(systemName: "envelope.badge.shield.half.filled").font(.system(size: 56)).foregroundStyle(Color.accentColor)
            Text("E-postanı doğrula").font(.title2.bold())
            Text("**\(viewModel.email)** adresine bir doğrulama bağlantısı gönderdik. Bağlantıya dokunduktan sonra aşağıdaki düğmeye bas.")
                .multilineTextAlignment(.center).foregroundStyle(.secondary)
            if let message = viewModel.message { ErrorBanner(message: message, isSuccess: viewModel.isSuccess) }
            Button { Task { await viewModel.confirmVerified() } } label: {
                Text("Doğruladım").bold().frame(maxWidth: .infinity)
            }
            .buttonStyle(.borderedProminent).controlSize(.large).disabled(viewModel.busy)
            Button("Bağlantıyı yeniden gönder") { Task { await viewModel.resend() } }
            Button("Çıkış yap", role: .destructive) { viewModel.signOut() }
        }
        .padding(24)
    }
}

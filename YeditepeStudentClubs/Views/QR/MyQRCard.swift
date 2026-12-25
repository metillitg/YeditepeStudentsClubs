import SwiftUI

/// Kulübün taratması için kısa ömürlü, sunucuda imzalanan öğrenci QR'ı. Düzenli yenilenir.
struct MyQRCard: View {
    @State private var viewModel: MyQRViewModel

    init(viewModel: MyQRViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        VStack(spacing: 16) {
            if let name = viewModel.fullName {
                VStack(spacing: 4) {
                    Text(name).font(.title3.bold())
                    Text(viewModel.studentNumberText).foregroundStyle(.secondary)
                }
            }
            Group {
                if let code = viewModel.qrString {
                    QRCodeView(text: code)
                    if viewModel.showsRawCode {
                        Text(code).font(.caption2.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                    }
                } else if let error = viewModel.error {
                    ErrorBanner(message: error)
                } else {
                    ProgressView().frame(height: 240)
                }
            }
            .frame(maxWidth: 300)
            Text("Etkinlik girişinde bu kodu görevliye göster. Güvenlik için kod periyodik olarak yenilenir.")
                .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
        }
        .task { await viewModel.keepTokenFresh() }
    }
}

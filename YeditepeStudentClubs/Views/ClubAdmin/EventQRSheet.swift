import SwiftUI

/// Kulübün ekranda gösterdiği, öğrencilerin tarayacağı etkinlik QR'ı.
struct EventQRSheet: View {
    @State private var viewModel: EventQRViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: EventQRViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 18) {
                Text(viewModel.event.title).font(.title3.bold()).multilineTextAlignment(.center)
                Text("Öğrenciler uygulamadaki “QR → Etkinliğe Katıl” bölümünden bu kodu taratır. Kod birkaç saniyede bir yenilenir; ekran görüntüsü işe yaramaz.")
                    .font(.footnote).foregroundStyle(.secondary).multilineTextAlignment(.center)
                if let code = viewModel.qrString {
                    QRCodeView(text: code).frame(maxWidth: 320)
                    if viewModel.showsRawCode {
                        Text(code).font(.caption2.monospaced()).foregroundStyle(.secondary).textSelection(.enabled)
                    }
                } else if let error = viewModel.error {
                    ErrorBanner(message: error)
                } else {
                    ProgressView().frame(height: 260)
                }
                Spacer(minLength: 0)
            }
            .padding(20)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Kapat") { dismiss() } } }
            .navigationBarTitleDisplayMode(.inline)
            .task { await viewModel.keepTokenFresh() }
        }
    }
}

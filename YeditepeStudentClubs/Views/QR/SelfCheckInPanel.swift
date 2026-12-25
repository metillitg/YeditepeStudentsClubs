import SwiftUI

/// Öğrencinin etkinlik girişindeki QR'ı taradığı panel.
struct SelfCheckInPanel: View {
    @State private var viewModel: SelfCheckInViewModel

    init(viewModel: SelfCheckInViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        VStack(spacing: 14) {
            Text("Etkinlik girişindeki QR kodu tara.").font(.subheadline).foregroundStyle(.secondary)
            ScannerPanel { raw in Task { await viewModel.handle(raw) } }
            if let result = viewModel.result { ResultBanner(result: result) }
            if viewModel.busy { ProgressView() }
        }
    }
}

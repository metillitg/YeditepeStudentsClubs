import SwiftUI

/// Kulüp, öğrencinin QR'ını okutarak yoklama alır.
struct StudentScanSheet: View {
    @State private var viewModel: StudentScanViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: StudentScanViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            VStack(spacing: 14) {
                Text("Öğrencinin “QR” sekmesindeki kodu okut. Tarama sürekli açık kalır.")
                    .font(.subheadline).foregroundStyle(.secondary).multilineTextAlignment(.center)
                ScannerPanel { raw in Task { await viewModel.handle(raw) } }
                if let result = viewModel.result { ResultBanner(result: result) }
                Spacer(minLength: 0)
            }
            .padding(16)
            .navigationTitle(viewModel.event.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar { ToolbarItem(placement: .confirmationAction) { Button("Bitti") { dismiss() } } }
        }
    }
}

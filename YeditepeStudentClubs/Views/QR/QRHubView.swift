import SwiftUI

/// Öğrenci QR sekmesi: kendi QR'ını gösterir veya etkinlik QR'ını tarayarak yoklamaya katılır.
struct QRHubView: View {
    private enum Mode: String, CaseIterable, Identifiable {
        case mine = "Kimliğim", scan = "Etkinliğe Katıl"
        var id: String { rawValue }
    }

    @Environment(AppContainer.self) private var container
    @State private var mode: Mode = .mine

    var body: some View {
        VStack(spacing: 16) {
            Picker("Mod", selection: $mode) {
                ForEach(Mode.allCases) { Text($0.rawValue).tag($0) }
            }
            .pickerStyle(.segmented)

            switch mode {
            case .mine: MyQRCard(viewModel: container.makeMyQRViewModel())
            case .scan: SelfCheckInPanel(viewModel: container.makeSelfCheckInViewModel())
            }
            Spacer(minLength: 0)
        }
        .padding(16)
        .navigationTitle("QR")
    }
}

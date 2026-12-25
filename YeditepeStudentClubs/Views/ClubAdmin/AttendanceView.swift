import SwiftUI

/// Etkinlik yoklaması: öğrenci QR'ını tara, etkinlik QR'ını göster veya numarayı elle gir.
struct AttendanceView: View {
    @State private var viewModel: AttendanceViewModel
    @Environment(AppContainer.self) private var container
    /// Yoklama düğmelerinin açık/kapalı durumu için "şimdi"; etkinlik saati gelince ekran kendiliğinden güncellensin.
    @State private var now = Date()

    init(viewModel: AttendanceViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        List {
            Section {
                Button { viewModel.showsScanner = true } label: { Label("Öğrenci QR'ı tara", systemImage: "qrcode.viewfinder") }
                Button { viewModel.showsEventQR = true } label: { Label("Etkinlik QR'ını göster", systemImage: "qrcode") }
                Button { viewModel.showsManual = true } label: { Label("Öğrenci numarası ile ekle", systemImage: "keyboard") }
            } header: {
                Text("Yoklama Al")
            } footer: {
                if let text = viewModel.unavailableText(at: now) {
                    Label(text, systemImage: "lock.fill")
                }
            }
            .disabled(!viewModel.canTakeAttendance(at: now))

            if let error = viewModel.error { BannerSection(message: error) }

            Section(viewModel.attendeesTitle) {
                if viewModel.loading { ProgressView() }
                else if viewModel.records.isEmpty { Text("Henüz kayıt yok.").foregroundStyle(.secondary) }
                ForEach(viewModel.records) { r in
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(viewModel.displayName(r)).font(.subheadline.weight(.semibold))
                            Text(r.studentNumber).font(.caption).foregroundStyle(.secondary)
                        }
                        Spacer()
                        VStack(alignment: .trailing, spacing: 2) {
                            Text(viewModel.timeText(r)).font(.caption)
                            Label(r.method.title, systemImage: r.method.symbol).font(.caption2).foregroundStyle(.secondary)
                        }
                    }
                    .swipeActions {
                        Button { viewModel.pendingDelete = r } label: { Label("Sil", systemImage: "trash") }.tint(.red)
                    }
                }
            }
        }
        .navigationTitle("Yoklama")
        .navigationBarTitleDisplayMode(.inline)
        .task { await viewModel.load() }
        .task {
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(15))
                now = Date()
            }
        }
        .refreshable { await viewModel.load() }
        .confirmationDialog("Yoklama kaydı silinsin mi?", isPresented: $viewModel.deleteDialogIsPresented,
                            titleVisibility: .visible, presenting: viewModel.pendingDelete) { r in
            Button("\(r.studentNumber) kaydını sil", role: .destructive) { Task { await viewModel.delete(r) } }
        } message: { r in Text(viewModel.displayName(r)) }
        .sheet(isPresented: $viewModel.showsScanner) {
            StudentScanSheet(viewModel: container.makeStudentScanViewModel(event: viewModel.event) { viewModel.add($0) })
        }
        .sheet(isPresented: $viewModel.showsEventQR) {
            EventQRSheet(viewModel: container.makeEventQRViewModel(event: viewModel.event))
        }
        .sheet(isPresented: $viewModel.showsManual) {
            ManualCheckInSheet(viewModel: container.makeManualCheckInViewModel(event: viewModel.event) { viewModel.add($0) })
        }
    }
}

import SwiftUI

/// Etkinlik oluştur / düzenle.
struct EventEditorView: View {
    @State private var viewModel: EventEditorViewModel
    @Environment(\.dismiss) private var dismiss

    init(viewModel: EventEditorViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        NavigationStack {
            Form {
                Section("Etkinlik") {
                    TextField("Başlık", text: $viewModel.draft.title)
                    TextField("Mekân", text: $viewModel.draft.location)
                }
                Section("Zaman") {
                    DatePicker("Başlangıç", selection: $viewModel.draft.startDate)
                    DatePicker("Bitiş", selection: $viewModel.draft.endDate, in: viewModel.draft.startDate...)
                }
                Section {
                    Toggle("Katılımcı kotası", isOn: $viewModel.limitsCapacity)
                    if viewModel.limitsCapacity {
                        LabeledContent("En fazla kişi") {
                            TextField("50", text: $viewModel.capacityText).keyboardType(.numberPad).multilineTextAlignment(.trailing)
                        }
                    }
                } footer: {
                    if viewModel.limitsCapacity { Text("Kota dolunca başka öğrenci bu etkinliği planına ekleyemez.") }
                }

                let clashes = viewModel.clashes
                if !clashes.isEmpty {
                    Section {
                        ForEach(clashes) { c in
                            VStack(alignment: .leading, spacing: 2) {
                                Text(c.event.title).font(.subheadline.weight(.semibold))
                                Text(c.subtitle).font(.caption).foregroundStyle(.secondary)
                            }
                        }
                    } header: {
                        Label("Bu saatte çakışan etkinlikler", systemImage: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                    } footer: {
                        Text("Yine de kaydedebilirsin; öğrenciler çakışmayı takvimde görüp tercih yapabilir.")
                    }
                }
                Section("Açıklama") {
                    TextField("Etkinlik detayları", text: $viewModel.draft.details, axis: .vertical).lineLimit(3...10)
                }
                if let error = viewModel.error { BannerSection(message: error) }
            }
            .environment(\.locale, Locale(identifier: "tr_TR"))
            .navigationTitle(viewModel.title)
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) { Button("İptal") { dismiss() } }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Kaydet") { Task { if await viewModel.save() { dismiss() } } }
                        .disabled(!viewModel.canSave)
                }
            }
            .onChange(of: viewModel.draft.startDate) { viewModel.startDateDidChange() }
        }
    }
}

import SwiftUI

struct ClubPageEditorView: View {
    @State private var viewModel: ClubPageEditorViewModel

    init(viewModel: ClubPageEditorViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        Group {
            if viewModel.draft != nil {
                form
            } else {
                ContentUnavailableView("Kulüp bulunamadı", systemImage: "questionmark.folder")
            }
        }
        .navigationTitle("Kulüp Sayfam")
        .task { viewModel.loadIfNeeded() }
    }

    /// `draft` nil iken oluşturulmaz; Binding'ler güvenli.
    private var form: some View {
        let draft = Binding<Club>(
            get: { viewModel.draft ?? placeholder },
            set: { viewModel.draft = $0 })
        return Form {
            Section("Temel Bilgiler") {
                TextField("Kulüp adı", text: draft.name)
                TextField("Kategori (örn. Teknoloji)", text: draft.category)
                TextField("Kısa slogan", text: draft.tagline)
            }

            Section("Hakkında") {
                TextField("Kulübünü detaylı anlat", text: draft.about, axis: .vertical).lineLimit(5...15)
            }

            Section("Görünüm") {
                HStack {
                    ForEach(viewModel.palette, id: \.self) { hex in
                        Circle().fill(Color(hex: hex)).frame(width: 30, height: 30)
                            .overlay(Circle().stroke(Color.primary, lineWidth: draft.wrappedValue.colorHex == hex ? 3 : 0))
                            .onTapGesture { draft.wrappedValue.colorHex = hex }
                    }
                }
                LazyVGrid(columns: Array(repeating: GridItem(.flexible()), count: 8), spacing: 10) {
                    ForEach(viewModel.symbols, id: \.self) { s in
                        Image(systemName: s).font(.title3).frame(width: 34, height: 34)
                            .background(draft.wrappedValue.symbol == s ? draft.wrappedValue.color.opacity(0.25) : Color.clear,
                                        in: RoundedRectangle(cornerRadius: 8))
                            .onTapGesture { draft.wrappedValue.symbol = s }
                    }
                }
                HStack { Text("Önizleme"); Spacer(); ClubAvatar(club: draft.wrappedValue, size: 44) }
            }

            Section("İletişim") {
                TextField("Instagram kullanıcı adı", text: draft.instagram)
                    .textInputAutocapitalization(.never).autocorrectionDisabled()
                TextField("İletişim e-postası", text: draft.contactEmail)
                    .keyboardType(.emailAddress).textInputAutocapitalization(.never).autocorrectionDisabled()
            }

            joinFormSection(draft)

            if let message = viewModel.message {
                BannerSection(message: message, isSuccess: viewModel.messageOK)
            }
        }
        .toolbar {
            ToolbarItem(placement: .confirmationAction) {
                Button("Kaydet") { Task { await viewModel.save() } }.disabled(!viewModel.canSave)
            }
        }
    }

    // MARK: Kaydolma formu

    @ViewBuilder private func joinFormSection(_ draft: Binding<Club>) -> some View {
        Section {
            Picker("Kaydolma yöntemi", selection: draft.joinForm.mode) {
                ForEach(JoinFormMode.allCases) { Text($0.title).tag($0) }
            }
            switch draft.wrappedValue.joinForm.mode {
            case .none:
                EmptyView()
            case .link:
                TextField("https://forms.gle/…", text: draft.joinForm.linkURL)
                    .keyboardType(.URL).textInputAutocapitalization(.never).autocorrectionDisabled()
            case .builtIn:
                ForEach(draft.joinForm.fields) { $field in
                    VStack(alignment: .leading) {
                        TextField("Soru", text: $field.label)
                        Toggle("Zorunlu", isOn: $field.isRequired).font(.caption)
                    }
                }
                .onDelete { draft.wrappedValue.joinForm.fields.remove(atOffsets: $0) }
                .onMove { draft.wrappedValue.joinForm.fields.move(fromOffsets: $0, toOffset: $1) }
                Button { viewModel.addQuestion() } label: { Label("Soru ekle", systemImage: "plus.circle") }
            }
        } header: {
            Text("Kaydolma Formu")
        } footer: {
            Text(viewModel.joinFormFooter)
        }
    }

    private var placeholder: Club {
        Club(id: "", name: "", kind: .club, category: "", tagline: "", about: "", colorHex: "#2F5BEA",
             symbol: "person.3.fill", instagram: "", contactEmail: "", joinForm: JoinForm())
    }
}

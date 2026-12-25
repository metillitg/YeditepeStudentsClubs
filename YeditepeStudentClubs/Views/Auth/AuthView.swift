import SwiftUI

struct AuthView: View {
    @State private var viewModel: AuthViewModel

    init(viewModel: AuthViewModel) { _viewModel = State(initialValue: viewModel) }

    var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                header

                Picker("Hesap türü", selection: $viewModel.kind) {
                    ForEach(AuthViewModel.Kind.allCases) { Text($0.rawValue).tag($0) }
                }
                .pickerStyle(.segmented)

                VStack(spacing: 12) {
                    if viewModel.kind == .student {
                        field("Okul e-postası (isim.soyisim@std.yeditepe.edu.tr)", text: $viewModel.email,
                              keyboard: .emailAddress, content: .username)
                        if viewModel.isSignUp {
                            field("Öğrenci numarası", text: $viewModel.number, keyboard: .numberPad)
                            field("Ad Soyad", text: $viewModel.fullName, content: .name)
                            field("Bölüm", text: $viewModel.department)
                        }
                    } else {
                        field("Kulüp e-postası", text: $viewModel.email, keyboard: .emailAddress, content: .username)
                    }
                    SecureField("Şifre", text: $viewModel.password)
                        .textContentType(viewModel.isSignUp ? .newPassword : .password)
                        .textFieldStyle(.roundedBorder)
                }

                if let message = viewModel.message {
                    ErrorBanner(message: message, isSuccess: viewModel.messageIsSuccess)
                }

                Button { Task { await viewModel.submit() } } label: {
                    HStack {
                        if viewModel.busy { ProgressView().tint(.white) }
                        Text(viewModel.submitTitle).bold()
                    }
                    .frame(maxWidth: .infinity)
                    .padding(.vertical, 6)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(!viewModel.canSubmit)

                if viewModel.kind == .student {
                    Button(viewModel.toggleSignUpTitle) { viewModel.toggleSignUp() }.font(.subheadline)
                } else {
                    Text("Kulüp hesapları yönetici tarafından oluşturulur.")
                        .font(.footnote).foregroundStyle(.secondary)
                }

                Button("Şifremi unuttum") { Task { await viewModel.resetPassword() } }.font(.footnote)

                if viewModel.showsDemoHint { demoHint }
            }
            .padding(.horizontal, 20)
            .padding(.bottom, 24)
        }
        .scrollDismissesKeyboard(.interactively)
        .onChange(of: viewModel.kind) { viewModel.kindDidChange() }
    }

    private var header: some View {
        VStack(spacing: 10) {
            Image(systemName: "person.3.fill")
                .font(.system(size: 34, weight: .semibold))
                .foregroundStyle(.white)
                .frame(width: 76, height: 76)
                .background(Color.accentColor.gradient, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
            Text("Yeditepe Student Clubs").font(.title2.bold())
            Text("Kulüpleri keşfet, etkinlikleri takip et.").font(.subheadline).foregroundStyle(.secondary)
        }
        .padding(.top, 32)
    }

    private func field(_ title: String, text: Binding<String>, keyboard: UIKeyboardType = .default,
                       content: UITextContentType? = nil) -> some View {
        TextField(title, text: text)
            .keyboardType(keyboard)
            .textContentType(content)
            .textInputAutocapitalization(keyboard == .default && content != .name ? .sentences : .never)
            .autocorrectionDisabled()
            .textFieldStyle(.roundedBorder)
    }

    private var demoHint: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label("Demo modu", systemImage: "wand.and.stars").font(.footnote.bold())
            Text(viewModel.demoStudentLine).font(.footnote.monospaced())
            Text(viewModel.demoClubLine).font(.footnote.monospaced())
            Button("Demo bilgileri doldur") { viewModel.fillDemoCredentials() }.font(.footnote)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

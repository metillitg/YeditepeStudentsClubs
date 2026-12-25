import SwiftUI

struct ClubAvatar: View {
    let club: Club
    var size: CGFloat = 48
    var body: some View {
        RoundedRectangle(cornerRadius: size * 0.28, style: .continuous)
            .fill(LinearGradient(colors: [club.color, club.color.opacity(0.7)], startPoint: .topLeading, endPoint: .bottomTrailing))
            .frame(width: size, height: size)
            .overlay(
                Image(systemName: club.symbol)
                    .font(.system(size: size * 0.45, weight: .semibold))
                    .foregroundStyle(.white)
            )
    }
}

struct Card<Content: View>: View {
    @ViewBuilder var content: Content
    var body: some View {
        content
            .padding(14)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

struct ErrorBanner: View {
    let message: String
    var isSuccess = false
    var body: some View {
        Label(message, systemImage: isSuccess ? "checkmark.circle.fill" : "exclamationmark.triangle.fill")
            .font(.subheadline)
            .foregroundStyle(isSuccess ? Color.green : Color.red)
            .padding(12)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background((isSuccess ? Color.green : Color.red).opacity(0.12), in: RoundedRectangle(cornerRadius: 12, style: .continuous))
    }
}

extension View {
    /// `message` doluysa uyarı gösterir; kapatılınca temizler.
    func errorAlert(_ message: Binding<String?>) -> some View {
        alert("Hata", isPresented: Binding(get: { message.wrappedValue != nil }, set: { if !$0 { message.wrappedValue = nil } })) {
            Button("Tamam", role: .cancel) {}
        } message: { Text(message.wrappedValue ?? "") }
    }
}

/// Seçilebilir hap şeklinde buton (kulüp kategori filtreleri).
struct ChipButton: View {
    let title: String
    let selected: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Text(title)
            .font(.subheadline.weight(.medium))
            .padding(.horizontal, 14).padding(.vertical, 7)
            .background(selected ? Color.accentColor : Color(.secondarySystemBackground), in: Capsule())
            .foregroundStyle(selected ? Color.white : Color.primary)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(selected ? .isSelected : [])
    }
}

/// Tarama / kayıt sonucu bandı.
struct ResultBanner: View {
    let result: ScanResult
    var body: some View { ErrorBanner(message: result.text, isSuccess: result.ok) }
}

/// Form/Liste içinde kenar boşluksuz tek bantlık bölüm (hata veya sonuç göstermek için).
struct BannerSection: View {
    let message: String
    var isSuccess = false
    var body: some View { Section { ErrorBanner(message: message, isSuccess: isSuccess).listRowInsets(EdgeInsets()) } }
}

/// Etkinlik satırı. Yalnızca hazır `EventRowItem`'ı çizer.
struct EventRow: View {
    let item: EventRowItem

    var body: some View {
        HStack(alignment: .top, spacing: 12) {
            VStack(alignment: .trailing, spacing: 2) {
                Text(item.startText).font(.subheadline.bold())
                Text(item.endText).font(.caption).foregroundStyle(.secondary)
            }
            .frame(width: 44)
            RoundedRectangle(cornerRadius: 2).fill(item.clubColorHex.clubColor).frame(width: 4)
            VStack(alignment: .leading, spacing: 3) {
                Text(item.event.title).font(.subheadline.weight(.semibold)).multilineTextAlignment(.leading)
                Text(item.clubName).font(.caption).foregroundStyle(.secondary)
                Label(item.event.location, systemImage: "mappin.and.ellipse").font(.caption).foregroundStyle(.secondary)
                if item.showsFull { Label("Kota dolu", systemImage: "person.fill.xmark").font(.caption.bold()).foregroundStyle(.red) }
            }
            Spacer(minLength: 4)
            VStack(spacing: 6) {
                if item.conflictCount > 0 {
                    Image(systemName: "exclamationmark.triangle.fill").foregroundStyle(.orange)
                        .accessibilityLabel("\(item.conflictCount) etkinlikle çakışıyor")
                }
                if item.isGoing {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(.green)
                        .accessibilityLabel("Katılacaksın")
                }
            }
        }
        .padding(12)
        .background(Color(.secondarySystemBackground), in: RoundedRectangle(cornerRadius: 14, style: .continuous))
    }
}

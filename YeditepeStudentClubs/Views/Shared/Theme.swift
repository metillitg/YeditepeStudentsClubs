import SwiftUI

extension Color {
    init(hex: String) {
        var s = hex.trimmingCharacters(in: CharacterSet(charactersIn: "#"))
        if s.count == 3 { s = s.map { "\($0)\($0)" }.joined() }
        var v: UInt64 = 0
        Scanner(string: s).scanHexInt64(&v)
        self.init(red: Double((v >> 16) & 0xFF) / 255, green: Double((v >> 8) & 0xFF) / 255, blue: Double(v & 0xFF) / 255)
    }
}

extension Club {
    /// Kulübün tema rengi. Model katmanı SwiftUI'den bağımsız kalsın diye burada (görünüm katmanında) tanımlıdır.
    var color: Color { Color(hex: colorHex) }
}

extension Optional where Wrapped == String {
    /// Kulüp rengi hex'i → `Color`; bilinmiyorsa gri.
    var clubColor: Color { map { Color(hex: $0) } ?? .gray }
}

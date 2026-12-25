import Foundation

extension String {
    /// Baştaki/sondaki boşlukları atar. Projede metin temizleme için tek yol budur.
    var trimmed: String { trimmingCharacters(in: .whitespaces) }

    /// Satır sonlarını da atar (çok satırlı cevaplar için).
    var trimmedLines: String { trimmingCharacters(in: .whitespacesAndNewlines) }
}

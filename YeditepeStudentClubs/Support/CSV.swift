import Foundation
import CoreTransferable
import UniformTypeIdentifiers

/// Basit CSV üretici. Türkçe Excel ondalık/liste ayracı olarak `;` kullandığı için ayraç `;`'dir.
enum CSV {
    static let separator = ";"

    /// Satırları CSV metnine çevirir. Her hücre tırnaklanır; metin `"` içeriyorsa ikiye katlanır.
    static func encode(_ rows: [[String]]) -> String {
        rows.map { $0.map(cell).joined(separator: separator) }.joined(separator: "\r\n") + "\r\n"
    }

    /// CSV enjeksiyonuna karşı: hücre `=`, `+`, `-`, `@`, sekme veya satır başı ile başlıyorsa Excel onu formül sayar;
    /// başına `'` koyarak düz metne çevririz. (Öğrencinin yazdığı cevaplar güvenilmez girdidir.)
    static func cell(_ value: String) -> String {
        var v = value
        if let first = v.first, "=+-@\t\r".contains(first) { v = "'" + v }
        return "\"" + v.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }
}

/// Paylaşım menüsüyle (`ShareLink`) verilebilen CSV dosyası. Excel'in Türkçe karakterleri doğru okuması için UTF-8 BOM eklenir.
struct CSVFile: Transferable {
    let fileName: String
    let content: String

    static var transferRepresentation: some TransferRepresentation {
        FileRepresentation(exportedContentType: .commaSeparatedText) { file in
            let url = FileManager.default.temporaryDirectory.appendingPathComponent(file.fileName)
            try file.data.write(to: url, options: .atomic)
            return SentTransferredFile(url)
        }
    }

    /// BOM + metin (UTF-8).
    var data: Data { Data([0xEF, 0xBB, 0xBF]) + Data(content.utf8) }
}

import Foundation

/// Tarama / kayıt sonucunun kullanıcıya gösterilen özeti. Metinler tek yerde üretilir.
struct ScanResult: Equatable {
    let text: String
    let ok: Bool

    static func success(_ text: String) -> ScanResult { ScanResult(text: text, ok: true) }
    static func failure(_ text: String) -> ScanResult { ScanResult(text: text, ok: false) }
    static func failure(_ error: Error) -> ScanResult { .failure(error.localizedDescription) }

    /// Kulüp yoklamasında kaydedilen öğrenci (adı yoksa numarası).
    static func checkedIn(_ record: AttendanceRecord) -> ScanResult {
        .success("✓ \(record.studentName.isEmpty ? record.studentNumber : record.studentName) kaydedildi")
    }
}

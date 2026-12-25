import Foundation

enum CheckInMethod: String, Codable {
    case studentQR   // kulüp öğrencinin QR'ını taradı
    case eventQR     // öğrenci etkinlik QR'ını taradı
    case manual      // öğrenci numarası elle girildi

    var title: String {
        switch self {
        case .studentQR: "Öğrenci QR"
        case .eventQR: "Etkinlik QR"
        case .manual: "Manuel"
        }
    }
    var symbol: String {
        switch self {
        case .studentQR, .eventQR: "qrcode"
        case .manual: "keyboard"
        }
    }
}

struct AttendanceRecord: Codable, Identifiable, Hashable {
    var id: String
    var eventId: String
    var studentNumber: String
    var studentName: String
    var checkedInAt: Date
    var method: CheckInMethod
}

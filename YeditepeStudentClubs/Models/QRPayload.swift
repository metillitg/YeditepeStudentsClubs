import Foundation

/// QR içeriği biçimleri:
///  - Öğrenci kimliği:  ysc://student/<kısa ömürlü token>
///  - Etkinlik girişi:  ysc://event/<etkinlikId>/<kısa ömürlü token>
/// Token'lar sunucuda imzalanır ve süresi kısadır; ekran görüntüsüyle paylaşılan kod işe yaramaz.
enum QRPayload: Equatable {
    case student(token: String)
    case event(id: String, token: String)

    static func studentString(token: String) -> String { "ysc://student/\(token)" }
    static func eventString(id: String, token: String) -> String { "ysc://event/\(id)/\(token)" }

    static func parse(_ raw: String) -> QRPayload? {
        guard let url = URL(string: raw.trimmedLines),
              url.scheme == "ysc", let host = url.host else { return nil }
        let parts = url.pathComponents.filter { $0 != "/" }
        switch host {
        case "student" where parts.count == 1:
            return .student(token: parts[0])
        case "event" where parts.count == 2:
            return .event(id: parts[0], token: parts[1])
        default:
            return nil
        }
    }
}

import Foundation

/// Mekanizmalar yalnızca öğrenci kulüplerine bağlı değildir: bölüm, üniversite birimi vb.
/// de organizatör olarak etkinlik açabilir.
enum OrganizerKind: String, Codable, CaseIterable, Identifiable {
    case club, department, university, other
    var id: String { rawValue }
    var title: String {
        switch self {
        case .club: "Öğrenci Kulübü"
        case .department: "Bölüm / Fakülte"
        case .university: "Üniversite Birimi"
        case .other: "Diğer"
        }
    }
}

enum JoinFormMode: String, Codable, CaseIterable, Identifiable {
    case none, link, builtIn
    var id: String { rawValue }
    var title: String {
        switch self {
        case .none: "Form yok"
        case .link: "Dış bağlantı (Google Forms vb.)"
        case .builtIn: "Uygulama içi form"
        }
    }
}

struct JoinFormField: Codable, Identifiable, Hashable {
    var id: String = UUID().uuidString
    var label: String
    var isRequired: Bool = true
}

struct JoinForm: Codable, Hashable {
    var mode: JoinFormMode = .none
    var linkURL: String = ""
    var fields: [JoinFormField] = []

    init() {}

    init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        mode = try c.decodeIfPresent(JoinFormMode.self, forKey: .mode) ?? .none
        linkURL = try c.decodeIfPresent(String.self, forKey: .linkURL) ?? ""
        fields = try c.decodeIfPresent([JoinFormField].self, forKey: .fields) ?? []
    }
}

struct Club: Codable, Identifiable, Hashable {
    var id: String
    var name: String
    var kind: OrganizerKind
    var category: String
    var tagline: String
    var about: String
    var colorHex: String
    var symbol: String          // SF Symbol adı
    var instagram: String
    var contactEmail: String
    var joinForm: JoinForm
}

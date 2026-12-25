import Foundation

enum UserRole: String, Codable {
    case student
    /// Kulüp / organizatör hesabı. Etkinlik oluşturabilir ve yoklama alabilir.
    case club
}

struct AppUser: Codable, Identifiable, Hashable {
    var id: String            // Firebase uid
    var role: UserRole
    var fullName: String
    var email: String
    var studentNumber: String?
    var department: String?
    var clubId: String?       // yalnızca role == .club için
}

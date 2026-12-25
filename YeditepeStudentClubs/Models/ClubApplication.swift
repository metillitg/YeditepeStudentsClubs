import Foundation

/// Başvuru gönderilirken bir sorunun cevabı. Soru metnini sunucu kendi form tanımından alır.
struct AnswerInput: Encodable, Hashable {
    var fieldId: String
    var value: String
}

/// Kulübün gördüğü başvurudaki soru ve cevabı.
struct Answer: Codable, Hashable {
    /// Formdaki sorunun kimliği; öğrencinin eski cevaplarını forma geri doldurmak için.
    var fieldId: String?
    var label: String
    var value: String
}

struct ClubApplication: Codable, Identifiable, Hashable {
    var id: String
    var clubId: String
    var studentNumber: String
    var studentName: String
    var answers: [Answer]
    var submittedAt: Date
}

import Foundation

/// Başvuruları tabloya çevirir: sabit sütunlar + formdaki her soru için bir sütun.
enum ApplicationsExport {
    static let fixedHeaders = ["Ad Soyad", "Öğrenci No", "Başvuru Tarihi"]

    /// - Parameter formQuestions: kulübün güncel form soruları (sütun sırası bunlara göre).
    ///   Form sonradan değiştirilmişse eski başvurulardaki farklı sorular da sona sütun olarak eklenir.
    static func csv(applications: [ClubApplication], formQuestions: [String]) -> String {
        var questions = formQuestions
        for app in applications {
            for a in app.answers where !questions.contains(a.label) { questions.append(a.label) }
        }

        var rows: [[String]] = [fixedHeaders + questions]
        for app in applications {
            let answers = questions.map { q in app.answers.first { $0.label == q }?.value ?? "" }
            rows.append([app.studentName, app.studentNumber, Fmt.dateTimeFull.string(from: app.submittedAt)] + answers)
        }
        return CSV.encode(rows)
    }
}

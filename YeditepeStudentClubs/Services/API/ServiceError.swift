import Foundation

enum ServiceError: LocalizedError {
    case message(String)
    case unauthorized
    case notFound

    var errorDescription: String? {
        switch self {
        case .message(let m): m
        case .unauthorized: "Oturum süresi doldu. Lütfen tekrar giriş yapın."
        case .notFound: "Kayıt bulunamadı."
        }
    }
}

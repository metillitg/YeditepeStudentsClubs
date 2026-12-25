import Foundation

/// Spring Boot + MongoDB backend'ine (bkz. `backend/`) Firebase ID token'ı ile istek atar.
final class RemoteAPI: ClubsAPI {
    private let baseURL: URL
    private let auth: AuthService
    private let session: URLSession

    init(baseURL: URL, auth: AuthService, session: URLSession = .shared) {
        self.baseURL = baseURL
        self.auth = auth
        self.session = session
    }

    private struct Empty: Decodable {}
    /// Backend başarılı tüm yanıtları `{"data": ...}` zarfıyla döndürür; zarf yalnızca burada açılır.
    private struct Envelope<T: Decodable>: Decodable { let data: T }
    private struct TokenResponse: Decodable { let token: String }
    private struct PlanResponse: Decodable { let eventIds: [String] }
    private struct GoingCountsResponse: Decodable { let counts: [String: Int] }
    private struct ProfileBody: Encodable { let studentNumber: String; let fullName: String; let department: String }
    private struct ErrorResponse: Decodable { let error: String }
    private struct AnyEncodable: Encodable {
        let value: Encodable
        func encode(to encoder: Encoder) throws { try value.encode(to: encoder) }
    }

    private func call<T: Decodable>(_ method: String, _ path: String, body: Encodable? = nil) async throws -> T {
        guard let url = URL(string: baseURL.absoluteString + path) else { throw ServiceError.message("Geçersiz adres.") }
        var req = URLRequest(url: url)
        req.httpMethod = method
        req.timeoutInterval = 20
        req.setValue("Bearer \(try await auth.idToken())", forHTTPHeaderField: "Authorization")
        if let body {
            req.setValue("application/json", forHTTPHeaderField: "Content-Type")
            req.httpBody = try JSON.encoder.encode(AnyEncodable(value: body))
        }

        let data: Data, response: URLResponse
        do { (data, response) = try await session.data(for: req) }
        catch { throw ServiceError.message("Sunucuya ulaşılamadı. İnternet bağlantınızı kontrol edin.") }

        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        switch status {
        case 200..<300:
            if T.self == Empty.self { return Empty() as! T }
            return try JSON.decoder.decode(Envelope<T>.self, from: data).data
        case 401: throw ServiceError.unauthorized
        case 404: throw ServiceError.notFound
        default:
            let msg = (try? JSON.decoder.decode(ErrorResponse.self, from: data))?.error
            throw ServiceError.message(msg ?? "Sunucu hatası (\(status)).")
        }
    }

    private func send(_ method: String, _ path: String, body: Encodable? = nil) async throws {
        let _: Empty = try await call(method, path, body: body)
    }

    // MARK: Profil

    func me() async throws -> AppUser? {
        do { return try await call("GET", "/me") } catch ServiceError.notFound { return nil }
    }

    func registerStudent(studentNumber: String, fullName: String, department: String) async throws -> AppUser {
        try await call("POST", "/me/register", body: ProfileBody(studentNumber: studentNumber, fullName: fullName, department: department))
    }

    func updateProfile(studentNumber: String, fullName: String, department: String) async throws -> AppUser {
        try await call("PUT", "/me", body: ProfileBody(studentNumber: studentNumber, fullName: fullName, department: department))
    }

    func deleteAccount() async throws { try await send("DELETE", "/me") }

    // MARK: Kulüpler

    func clubs() async throws -> [Club] { try await call("GET", "/clubs") }

    func updateClub(_ club: Club) async throws -> Club { try await call("PUT", "/clubs/\(club.id)", body: club) }

    func submitApplication(clubId: String, answers: [AnswerInput]) async throws {
        struct Body: Encodable { let answers: [AnswerInput] }
        try await send("POST", "/clubs/\(clubId)/applications", body: Body(answers: answers))
    }

    func myApplication(clubId: String) async throws -> ClubApplication? {
        do { return try await call("GET", "/clubs/\(clubId)/applications/me") } catch ServiceError.notFound { return nil }
    }

    func applications(clubId: String) async throws -> [ClubApplication] {
        try await call("GET", "/clubs/\(clubId)/applications")
    }

    func deleteApplication(clubId: String, applicationId: String) async throws {
        try await send("DELETE", "/clubs/\(clubId)/applications/\(applicationId)")
    }

    // MARK: Etkinlikler

    func events() async throws -> [ClubEvent] { try await call("GET", "/events") }

    func createEvent(_ event: ClubEvent) async throws -> ClubEvent { try await call("POST", "/events", body: event) }

    func updateEvent(_ event: ClubEvent) async throws -> ClubEvent { try await call("PUT", "/events/\(event.id)", body: event) }

    func deleteEvent(id: String) async throws { try await send("DELETE", "/events/\(id)") }

    // MARK: Plan

    func myPlan() async throws -> [String] {
        let r: PlanResponse = try await call("GET", "/me/plan")
        return r.eventIds
    }

    func setGoing(eventId: String, going: Bool) async throws {
        struct Body: Encodable { let going: Bool }
        try await send("PUT", "/events/\(eventId)/going", body: Body(going: going))
    }

    func goingCounts(clubId: String) async throws -> [String: Int] {
        let r: GoingCountsResponse = try await call("GET", "/clubs/\(clubId)/going-counts")
        return r.counts
    }

    // MARK: Yoklama

    func attendance(eventId: String) async throws -> [AttendanceRecord] {
        try await call("GET", "/events/\(eventId)/attendance")
    }

    func deleteAttendance(eventId: String, recordId: String) async throws {
        try await send("DELETE", "/events/\(eventId)/attendance/\(recordId)")
    }

    func checkIn(eventId: String, studentNumber: String?, studentToken: String?) async throws -> AttendanceRecord {
        struct Body: Encodable { let studentNumber: String?; let studentToken: String? }
        return try await call("POST", "/events/\(eventId)/checkin", body: Body(studentNumber: studentNumber, studentToken: studentToken))
    }

    func selfCheckIn(eventId: String, token: String) async throws -> AttendanceRecord {
        struct Body: Encodable { let token: String }
        return try await call("POST", "/events/\(eventId)/self-checkin", body: Body(token: token))
    }

    func eventCheckInToken(eventId: String) async throws -> String {
        let r: TokenResponse = try await call("GET", "/events/\(eventId)/checkin-code")
        return r.token
    }

    func studentQRToken() async throws -> String {
        let r: TokenResponse = try await call("GET", "/me/qr-token")
        return r.token
    }
}

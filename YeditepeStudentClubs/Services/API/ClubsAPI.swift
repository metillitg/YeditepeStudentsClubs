import Foundation

/// Veri API'si (MongoDB destekli Spring Boot backend). Gerçeği `RemoteAPI`, demo hâli `DemoBackend`.
/// ViewModel ve Store'lar yalnızca bu protokole bağımlıdır.
protocol ClubsAPI: AnyObject {
    // Profil
    func me() async throws -> AppUser?
    func registerStudent(studentNumber: String, fullName: String, department: String) async throws -> AppUser
    func updateProfile(studentNumber: String, fullName: String, department: String) async throws -> AppUser
    /// Hesabı ve kişisel verileri kalıcı olarak siler (Firebase hesabı dahil).
    func deleteAccount() async throws

    // Kulüpler
    func clubs() async throws -> [Club]
    func updateClub(_ club: Club) async throws -> Club
    func submitApplication(clubId: String, answers: [AnswerInput]) async throws
    /// Öğrencinin bu kulübe yaptığı başvuru; yoksa `nil`.
    func myApplication(clubId: String) async throws -> ClubApplication?
    func applications(clubId: String) async throws -> [ClubApplication]
    func deleteApplication(clubId: String, applicationId: String) async throws

    // Etkinlikler
    func events() async throws -> [ClubEvent]
    func createEvent(_ event: ClubEvent) async throws -> ClubEvent
    func updateEvent(_ event: ClubEvent) async throws -> ClubEvent
    func deleteEvent(id: String) async throws

    // Öğrencinin planı ("Katılacağım")
    func myPlan() async throws -> [String]
    func setGoing(eventId: String, going: Bool) async throws
    /// Kulübün etkinlikleri için "Katılacağım" sayıları (etkinlik id'si → kişi).
    func goingCounts(clubId: String) async throws -> [String: Int]

    // Yoklama
    func attendance(eventId: String) async throws -> [AttendanceRecord]
    func deleteAttendance(eventId: String, recordId: String) async throws
    func checkIn(eventId: String, studentNumber: String?, studentToken: String?) async throws -> AttendanceRecord
    func selfCheckIn(eventId: String, token: String) async throws -> AttendanceRecord
    func eventCheckInToken(eventId: String) async throws -> String
    func studentQRToken() async throws -> String
}

import Foundation

/// Firebase ve sunucu olmadan çalışan bellek içi demo uygulaması (`AppConfig.useDemoServices`).
/// Hem `AuthService` hem `ClubsAPI` protokolünü uygular; veriler uygulama kapanınca sıfırlanır.
///
/// Demo hesaplar:
///   Öğrenci → numara 20210001 / şifre demo1234
///   Kulüp   → bilgisayar@demo.local / şifre demo1234 (Bilgisayar Topluluğu)
final class DemoBackend: AuthService, ClubsAPI {
    static let studentNumber = "20210001"
    static let studentEmail = "demo.ogrenci@std.yeditepe.edu.tr"
    static let clubEmail = "bilgisayar@demo.local"
    static let password = "demo1234"

    private struct Account { var uid: String; var email: String; var password: String }

    private let lock = NSLock()
    private var accounts: [Account] = []
    private var users: [String: AppUser] = [:]
    private var session: AuthSession?
    private var clubList: [Club] = []
    private var eventList: [ClubEvent] = []
    private var plan: [String: Set<String>] = [:]
    private var applicationList: [ClubApplication] = []
    private var records: [AttendanceRecord] = []
    /// QR ile alınan yoklamanın sahibi (kayıt id → uid). Elle girilen numara bir hesaba bağlanmaz.
    private var recordOwners: [String: String] = [:]

    init() { seed() }

    private func sync<T>(_ body: () throws -> T) rethrows -> T { try lock.withLock(body) }
    private func lag() async { try? await Task.sleep(nanoseconds: 120_000_000) }

    // MARK: - AuthService

    var currentSession: AuthSession? { sync { session } }

    func signUp(email: String, password: String) async throws -> AuthSession {
        await lag()
        return try sync {
            guard !accounts.contains(where: { $0.email == email }) else {
                throw ServiceError.message("Bu e-posta ile zaten bir hesap var. Giriş yapmayı deneyin.")
            }
            guard password.count >= 6 else { throw ServiceError.message("Şifre en az 6 karakter olmalı.") }
            let acc = Account(uid: "u-\(UUID().uuidString.prefix(8))", email: email, password: password)
            accounts.append(acc)
            let s = AuthSession(uid: acc.uid, email: email, isEmailVerified: true)
            session = s
            return s
        }
    }

    func signIn(email: String, password: String) async throws -> AuthSession {
        await lag()
        return try sync {
            guard let acc = accounts.first(where: { $0.email == email && $0.password == password }) else {
                throw ServiceError.message("E-posta veya şifre hatalı.")
            }
            let s = AuthSession(uid: acc.uid, email: acc.email, isEmailVerified: true)
            session = s
            return s
        }
    }

    func signOut() throws { sync { session = nil } }
    func resendVerification() async throws {}
    func reloadSession() async throws -> AuthSession? { sync { session } }
    func sendPasswordReset(email: String) async throws { await lag() }
    func idToken() async throws -> String { "demo-token" }

    // MARK: - Yardımcılar

    private func currentUser() throws -> AppUser {
        guard let s = session, let u = users[s.uid] else { throw ServiceError.unauthorized }
        return u
    }

    private func requireClub(owning clubId: String) throws -> AppUser {
        let u = try currentUser()
        guard u.role == .club, u.clubId == clubId else { throw ServiceError.message("Bu işlem için yetkiniz yok.") }
        return u
    }

    /// Yoklama yalnızca etkinlik saatlerinde alınır (backend ile aynı kural: `ClubEvent.attendanceAvailability`).
    private func requireAttendanceOpen(_ e: ClubEvent) throws {
        switch e.attendanceAvailability() {
        case .open: return
        case .notStarted: throw ServiceError.message("Yoklama, etkinlik başladığında açılır.")
        case .closed: throw ServiceError.message("Etkinlik sona erdi; yoklama kapandı.")
        }
    }

    private func requireStudent() throws -> AppUser {
        let u = try currentUser()
        guard u.role == .student else { throw ServiceError.message("Bu işlem yalnızca öğrenciler içindir.") }
        return u
    }

    // MARK: - Profil

    func me() async throws -> AppUser? {
        await lag()
        return sync { session.flatMap { users[$0.uid] } }
    }

    func registerStudent(studentNumber: String, fullName: String, department: String) async throws -> AppUser {
        await lag()
        return try sync {
            guard let s = session else { throw ServiceError.unauthorized }
            if let existing = users[s.uid] { return existing }
            let number = studentNumber.trimmed
            guard StudentNumber.isValid(number) else {
                throw ServiceError.message("Geçerli bir öğrenci numarası girin (\(StudentNumber.lengthRange.lowerBound)–\(StudentNumber.lengthRange.upperBound) rakam).")
            }
            guard !users.values.contains(where: { $0.studentNumber == number }) else {
                throw ServiceError.message("Bu öğrenci numarası ile zaten bir hesap var.")
            }
            let u = AppUser(id: s.uid, role: .student, fullName: fullName, email: s.email,
                            studentNumber: number, department: department, clubId: nil)
            users[s.uid] = u
            return u
        }
    }

    func updateProfile(studentNumber: String, fullName: String, department: String) async throws -> AppUser {
        await lag()
        return try sync {
            let old = try requireStudent()
            guard !users.values.contains(where: { $0.id != old.id && $0.studentNumber == studentNumber }) else {
                throw ServiceError.message("Bu öğrenci numarası ile zaten bir hesap var.")
            }
            var u = old
            u.studentNumber = studentNumber
            u.fullName = fullName
            u.department = department
            users[u.id] = u
            if old.studentNumber != studentNumber { clearNameOnManualRecords(old.studentNumber) }
            // Doğru numara etkinliğe zaten elle eklenmişse tek kayıt kalır.
            let all = records
            records.removeAll { r in
                recordOwners[r.id] == u.id &&
                    all.contains { $0.id != r.id && $0.eventId == r.eventId && $0.studentNumber == studentNumber }
            }
            for i in records.indices where recordOwners[records[i].id] == u.id {
                records[i].studentNumber = studentNumber
                records[i].studentName = fullName
            }
            for i in applicationList.indices where applicationList[i].studentNumber == old.studentNumber {
                applicationList[i].studentNumber = studentNumber
                applicationList[i].studentName = fullName
            }
            return u
        }
    }

    func deleteAccount() async throws {
        await lag()
        try sync {
            let u = try requireStudent()
            plan[u.id] = nil
            applicationList.removeAll { $0.studentNumber == u.studentNumber }
            records.removeAll { recordOwners[$0.id] == u.id }
            clearNameOnManualRecords(u.studentNumber)
            users[u.id] = nil
            accounts.removeAll { $0.uid == u.id }
        }
    }

    private func clearNameOnManualRecords(_ number: String?) {
        for i in records.indices where records[i].method == .manual && records[i].studentNumber == number {
            records[i].studentName = ""
        }
    }

    // MARK: - Kulüpler

    func clubs() async throws -> [Club] { await lag(); return sync { clubList } }

    func updateClub(_ club: Club) async throws -> Club {
        await lag()
        return try sync {
            _ = try requireClub(owning: club.id)
            guard let i = clubList.firstIndex(where: { $0.id == club.id }) else { throw ServiceError.notFound }
            clubList[i] = club
            return club
        }
    }

    func submitApplication(clubId: String, answers: [AnswerInput]) async throws {
        await lag()
        try sync {
            let u = try requireStudent()
            guard let form = clubList.first(where: { $0.id == clubId })?.joinForm else { throw ServiceError.notFound }
            let labeled = form.fields.map { field in
                Answer(fieldId: field.id, label: field.label, value: answers.first { $0.fieldId == field.id }?.value ?? "")
            }
            applicationList.removeAll { $0.clubId == clubId && $0.studentNumber == u.studentNumber }
            applicationList.append(ClubApplication(id: UUID().uuidString, clubId: clubId,
                                                   studentNumber: u.studentNumber ?? "", studentName: u.fullName,
                                                   answers: labeled, submittedAt: Date()))
        }
    }

    func myApplication(clubId: String) async throws -> ClubApplication? {
        await lag()
        return try sync {
            let u = try requireStudent()
            return applicationList.first { $0.clubId == clubId && $0.studentNumber == u.studentNumber }
        }
    }

    func applications(clubId: String) async throws -> [ClubApplication] {
        await lag()
        return try sync {
            _ = try requireClub(owning: clubId)
            return applicationList.filter { $0.clubId == clubId }.sorted { $0.submittedAt > $1.submittedAt }
        }
    }

    func deleteApplication(clubId: String, applicationId: String) async throws {
        await lag()
        try sync {
            _ = try requireClub(owning: clubId)
            guard applicationList.contains(where: { $0.id == applicationId && $0.clubId == clubId }) else { throw ServiceError.notFound }
            applicationList.removeAll { $0.id == applicationId }
        }
    }

    // MARK: - Etkinlikler

    func events() async throws -> [ClubEvent] {
        await lag()
        return sync { eventList.map(withRemaining).sorted { $0.startDate < $1.startDate } }
    }

    private func withRemaining(_ event: ClubEvent) -> ClubEvent {
        var e = event
        e.remainingCapacity = e.capacity.map { max(0, $0 - goingCount(e.id)) }
        return e
    }

    private func goingCount(_ eventId: String) -> Int { plan.values.filter { $0.contains(eventId) }.count }

    func createEvent(_ event: ClubEvent) async throws -> ClubEvent {
        await lag()
        return try sync {
            let u = try currentUser()
            guard u.role == .club, let clubId = u.clubId else { throw ServiceError.message("Bu işlem için yetkiniz yok.") }
            guard event.endDate > event.startDate else { throw ServiceError.message("Bitiş saati başlangıçtan sonra olmalı.") }
            var e = event
            e.id = UUID().uuidString
            e.clubId = clubId
            eventList.append(e)
            return withRemaining(e)
        }
    }

    func updateEvent(_ event: ClubEvent) async throws -> ClubEvent {
        await lag()
        return try sync {
            guard let i = eventList.firstIndex(where: { $0.id == event.id }) else { throw ServiceError.notFound }
            _ = try requireClub(owning: eventList[i].clubId)
            guard event.endDate > event.startDate else { throw ServiceError.message("Bitiş saati başlangıçtan sonra olmalı.") }
            var e = event
            e.clubId = eventList[i].clubId
            eventList[i] = e
            return withRemaining(e)
        }
    }

    func deleteEvent(id: String) async throws {
        await lag()
        try sync {
            guard let i = eventList.firstIndex(where: { $0.id == id }) else { throw ServiceError.notFound }
            _ = try requireClub(owning: eventList[i].clubId)
            eventList.remove(at: i)
            records.removeAll { $0.eventId == id }
            for key in plan.keys { plan[key]?.remove(id) }
        }
    }

    // MARK: - Plan

    func myPlan() async throws -> [String] {
        await lag()
        return try sync {
            let u = try requireStudent()
            return Array(plan[u.id] ?? [])
        }
    }

    func setGoing(eventId: String, going: Bool) async throws {
        try sync {
            let u = try requireStudent()
            guard let e = eventList.first(where: { $0.id == eventId }) else { throw ServiceError.notFound }
            if going, let capacity = e.capacity, plan[u.id]?.contains(eventId) != true,
               goingCount(eventId) >= capacity {
                throw ServiceError.message("Kota dolu: bu etkinlik en fazla \(capacity) kişilik.")
            }
            if going { plan[u.id, default: []].insert(eventId) } else { plan[u.id]?.remove(eventId) }
        }
    }

    func goingCounts(clubId: String) async throws -> [String: Int] {
        await lag()
        return try sync {
            _ = try requireClub(owning: clubId)
            return Dictionary(uniqueKeysWithValues: eventList.filter { $0.clubId == clubId }.map { e in
                (e.id, goingCount(e.id))
            })
        }
    }

    // MARK: - Yoklama

    func attendance(eventId: String) async throws -> [AttendanceRecord] {
        await lag()
        return try sync {
            guard let e = eventList.first(where: { $0.id == eventId }) else { throw ServiceError.notFound }
            _ = try requireClub(owning: e.clubId)
            return records.filter { $0.eventId == eventId }.sorted { $0.checkedInAt > $1.checkedInAt }
        }
    }

    func deleteAttendance(eventId: String, recordId: String) async throws {
        await lag()
        try sync {
            guard let e = eventList.first(where: { $0.id == eventId }) else { throw ServiceError.notFound }
            _ = try requireClub(owning: e.clubId)
            guard let i = records.firstIndex(where: { $0.id == recordId && $0.eventId == eventId }) else { throw ServiceError.notFound }
            records.remove(at: i)
        }
    }

    func checkIn(eventId: String, studentNumber: String?, studentToken: String?) async throws -> AttendanceRecord {
        await lag()
        return try sync {
            guard let e = eventList.first(where: { $0.id == eventId }) else { throw ServiceError.notFound }
            _ = try requireClub(owning: e.clubId)
            try requireAttendanceOpen(e)

            let number: String, name: String, method: CheckInMethod
            var owner: String?
            if let token = studentToken {
                guard token.hasPrefix("demo-st-"), let u = users[String(token.dropFirst(8))], let n = u.studentNumber else {
                    throw ServiceError.message("Geçersiz veya süresi dolmuş QR kod.")
                }
                number = n; name = u.fullName; method = .studentQR; owner = u.id
            } else if let n = studentNumber?.trimmed, StudentNumber.isValid(n) {
                number = n; method = .manual
                name = users.values.first(where: { $0.studentNumber == n })?.fullName ?? ""
            } else {
                throw ServiceError.message("Geçerli bir öğrenci numarası girin.")
            }
            return try addRecord(eventId: eventId, owner: owner, number: number, name: name, method: method)
        }
    }

    func selfCheckIn(eventId: String, token: String) async throws -> AttendanceRecord {
        await lag()
        return try sync {
            let u = try requireStudent()
            guard token == "demo-ev-\(eventId)", let e = eventList.first(where: { $0.id == eventId }) else {
                throw ServiceError.message("Geçersiz veya süresi dolmuş QR kod.")
            }
            try requireAttendanceOpen(e)
            return try addRecord(eventId: eventId, owner: u.id, number: u.studentNumber ?? "", name: u.fullName, method: .eventQR)
        }
    }

    func eventCheckInToken(eventId: String) async throws -> String {
        try sync {
            guard let e = eventList.first(where: { $0.id == eventId }) else { throw ServiceError.notFound }
            _ = try requireClub(owning: e.clubId)
            try requireAttendanceOpen(e)
            return "demo-ev-\(eventId)"
        }
    }

    func studentQRToken() async throws -> String {
        try sync {
            let u = try requireStudent()
            return "demo-st-\(u.id)"
        }
    }

    private func addRecord(eventId: String, owner: String?, number: String, name: String, method: CheckInMethod) throws -> AttendanceRecord {
        guard !records.contains(where: { $0.eventId == eventId && $0.studentNumber == number }) else {
            throw ServiceError.message("Bu öğrenci zaten yoklamada kayıtlı.")
        }
        let r = AttendanceRecord(id: UUID().uuidString, eventId: eventId, studentNumber: number,
                                 studentName: name, checkedInAt: Date(), method: method)
        records.append(r)
        recordOwners[r.id] = owner
        return r
    }

    // MARK: - Demo verisi

    private func seed() {
        let cal = Calendar.current
        func at(_ dayOffset: Int, _ hour: Int, _ minute: Int = 0) -> Date {
            let base = cal.date(byAdding: .day, value: dayOffset, to: cal.startOfDay(for: Date()))!
            return cal.date(bySettingHour: hour, minute: minute, second: 0, of: base)!
        }

        let studentEmail = Self.studentEmail
        accounts = [
            Account(uid: "demo-student", email: studentEmail, password: Self.password),
            Account(uid: "demo-club", email: Self.clubEmail, password: Self.password),
        ]
        users = [
            "demo-student": AppUser(id: "demo-student", role: .student, fullName: "Demo Öğrenci", email: studentEmail,
                                    studentNumber: Self.studentNumber, department: "Bilgisayar Mühendisliği", clubId: nil),
            "demo-club": AppUser(id: "demo-club", role: .club, fullName: "Bilgisayar Topluluğu", email: Self.clubEmail,
                                 studentNumber: nil, department: nil, clubId: "c1"),
            "s2": AppUser(id: "s2", role: .student, fullName: "Ayşe Yılmaz", email: "ayse.yilmaz@std.yeditepe.edu.tr",
                          studentNumber: "20210002", department: "Endüstri Mühendisliği", clubId: nil),
            "s3": AppUser(id: "s3", role: .student, fullName: "Mehmet Kaya", email: "mehmet.kaya@std.yeditepe.edu.tr",
                          studentNumber: "20210003", department: "Mimarlık", clubId: nil),
        ]

        func club(_ id: String, _ name: String, _ kind: OrganizerKind, _ cat: String, _ tag: String, _ about: String,
                  _ color: String, _ symbol: String, _ insta: String, _ form: JoinForm) -> Club {
            Club(id: id, name: name, kind: kind, category: cat, tagline: tag, about: about, colorHex: color,
                 symbol: symbol, instagram: insta, contactEmail: "\(insta)@demo.local", joinForm: form)
        }
        var builtIn1 = JoinForm(); builtIn1.mode = .builtIn
        builtIn1.fields = [JoinFormField(label: "Neden katılmak istiyorsun?"), JoinFormField(label: "Programlama deneyimin", isRequired: false)]
        var builtIn2 = JoinForm(); builtIn2.mode = .builtIn
        builtIn2.fields = [JoinFormField(label: "Çaldığın enstrüman / ses grubu"), JoinFormField(label: "Kaç yıldır müzikle ilgileniyorsun?")]
        var link1 = JoinForm(); link1.mode = .link; link1.linkURL = "https://forms.gle/ornek-fotograf"
        var link2 = JoinForm(); link2.mode = .link; link2.linkURL = "https://forms.gle/ornek-girisim"

        clubList = [
            club("c1", "Bilgisayar Topluluğu", .club, "Teknoloji", "Kod yaz, üret, paylaş.",
                 "Yazılım, yapay zekâ ve oyun geliştirme alanlarında atölyeler, hackathonlar ve sektör konuşmaları düzenliyoruz. Her seviyeden öğrenciye açığız.",
                 "#2F5BEA", "laptopcomputer", "yu_bilgisayar", builtIn1),
            club("c2", "Fotoğraf Kulübü", .club, "Sanat", "Kampüsü kadrajla.",
                 "Haftalık fotoğraf yürüyüşleri, stüdyo çekimleri ve dönem sonu sergisi. Telefonla çeken de profesyonel makineyle çeken de bizden.",
                 "#8E44AD", "camera.fill", "yu_fotograf", link1),
            club("c3", "Müzik Topluluğu", .club, "Sanat", "Sahne senin.",
                 "Akustik geceler, açık mikrofon etkinlikleri ve topluluk orkestrası. Provalar haftada iki gün.",
                 "#E84393", "music.note", "yu_muzik", builtIn2),
            club("c4", "Girişimcilik Kulübü", .club, "Kariyer", "Fikrini şirkete dönüştür.",
                 "Girişimcilerle sohbetler, pitch günleri ve mentorluk programı. Yatırımcılarla tanışma fırsatı.",
                 "#F39C12", "lightbulb.fill", "yu_girisim", link2),
            club("c5", "Doğa Sporları Kulübü", .club, "Spor", "Şehrin dışına çık.",
                 "Doğa yürüyüşleri, kaya tırmanışı ve kamp geceleri. Ekipman kulüpten.",
                 "#27AE60", "figure.hiking", "yu_doga", JoinForm()),
            club("c6", "Tiyatro Topluluğu", .club, "Sanat", "Perde açılıyor.",
                 "Her dönem bir büyük oyun, çok sayıda atölye. Oyunculuk, yönetmenlik, dekor ve ışık ekibi arıyoruz.",
                 "#C0392B", "theatermasks.fill", "yu_tiyatro", JoinForm()),
            club("c7", "Kariyer Merkezi", .university, "Kariyer", "Mezuniyete giden yol.",
                 "Üniversitenin kariyer birimi: staj, kariyer fuarları ve CV atölyeleri. (Kulüp dışı organizatör örneği.)",
                 "#16A085", "briefcase.fill", "yu_kariyer", JoinForm()),
        ]

        let now = Date()
        func ev(_ id: String, _ club: String, _ title: String, _ details: String, _ loc: String,
                _ start: Date, _ end: Date) -> ClubEvent {
            ClubEvent(id: id, clubId: club, title: title, details: details, location: loc, startDate: start, endDate: end)
        }
        eventList = [
            ev("e0", "c1", "Canlı: SwiftUI ile iOS Geliştirme", "Sıfırdan bir uygulama yazıyoruz. Dizüstü bilgisayarınızı getirin.", "Mühendislik B-201",
               now.addingTimeInterval(-1_800), now.addingTimeInterval(5_400)),
            ev("e1", "c2", "Sokak Fotoğrafçılığı Atölyesi", "Kampüs çevresinde pratik çekimler.", "Sanat Atölyesi", at(1, 14), at(1, 16)),
            ev("e2", "c3", "Akustik Gece", "Topluluk üyelerinden canlı akustik performanslar.", "Kampüs Amfi", at(1, 15), at(1, 17, 30)),
            ev("e3", "c4", "Startup Pitch Günü", "Beş ekip jüri karşısında sunum yapıyor.", "Konferans Salonu", at(1, 15, 30), at(1, 18)),
            ev("e4", "c7", "Kariyer Fuarı", "40+ şirket standında. CV'nizi getirin.", "Spor Salonu", at(2, 10), at(2, 16)),
            ev("e5", "c1", "Hackathon Bilgilendirme Toplantısı", "Takım kurma ve kurallar.", "Mühendislik B-105", at(2, 13), at(2, 14)),
            ev("e6", "c5", "Polonezköy Doğa Yürüyüşü", "Servis 08:00'de ana kapıdan kalkacak.", "Ana Kapı", at(3, 8), at(3, 17)),
            ev("e7", "c6", "Oyuncu Seçmeleri", "Yeni dönem oyunu için seçmeler.", "Tiyatro Salonu", at(4, 17), at(4, 19)),
            ev("e8", "c3", "Açık Mikrofon", "Sahne herkese açık.", "Kafeterya", at(4, 18), at(4, 20)),
            ev("e9", "c4", "Girişimci Sohbetleri", "Konuk: başarılı bir mezun girişimci.", "Konferans Salonu", at(6, 12), at(6, 13, 30)),
            ev("e10", "c2", "Fotoğraf Sergisi Açılışı", "Dönem sergisi kokteyl ile açılıyor.", "Sergi Alanı", at(7, 18), at(7, 20)),
            ev("e11", "c1", "Algoritma Yarışması", "Bireysel yarışma, ödüllü.", "Mühendislik Lab-3", at(8, 10), at(8, 13)),
            ev("e12", "c5", "Kaya Tırmanışı Eğitimi", "Temel güvenlik ve düğümler.", "Spor Salonu", at(8, 11), at(8, 12, 30)),
            ev("e13", "c3", "Bahar Konseri", "Dönemin büyük konseri.", "Kampüs Amfi", at(-3, 19), at(-3, 21)),
            ev("e14", "c6", "Tiyatro Gösterisi", "Dönem oyunu.", "Tiyatro Salonu", at(-5, 20), at(-5, 22)),
        ]

        // "Kota dolu" hatasını denemek için: Girişimci Sohbetleri 2 kişilik ve dolu.
        for i in eventList.indices where eventList[i].id == "e9" { eventList[i].capacity = 2 }
        plan = ["demo-student": ["e1"], "s2": ["e9"], "s3": ["e9"]]
        records = [
            AttendanceRecord(id: "r1", eventId: "e13", studentNumber: "20210002", studentName: "Ayşe Yılmaz",
                             checkedInAt: at(-3, 19, 10), method: .studentQR),
        ]
        recordOwners = ["r1": "s2"]
    }
}

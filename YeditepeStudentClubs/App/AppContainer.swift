import Foundation
import Observation

/// Bağımlılık kökü: servisleri, ortak Store'u ve oturumu bir kez kurar; tüm ViewModel'leri buradan üretilir.
/// Görünümler ViewModel'i kendileri oluşturmaz; `@Environment(AppContainer.self)` üzerinden `make…` çağırır.
@MainActor @Observable
final class AppContainer {
    let session: SessionViewModel

    private let auth: AuthService
    private let api: ClubsAPI
    private let store: DataStore

    init() {
        if AppConfig.useDemoServices {
            let demo = DemoBackend()
            auth = demo
            api = demo
        } else {
            let firebase = FirebaseAuthService()
            auth = firebase
            api = RemoteAPI(baseURL: AppConfig.apiBaseURL, auth: firebase)
        }
        store = DataStore(api: api)
        session = SessionViewModel(auth: auth, api: api, store: store)
    }

    // MARK: Oturum / kimlik

    func makeAuthViewModel() -> AuthViewModel { AuthViewModel(session: session) }
    func makeVerifyEmailViewModel(email: String) -> VerifyEmailViewModel { VerifyEmailViewModel(email: email, session: session) }
    func makeCompleteProfileViewModel(email: String, draft: SessionViewModel.ProfileDraft) -> CompleteProfileViewModel {
        CompleteProfileViewModel(email: email, draft: draft, session: session)
    }
    func makeProfileViewModel() -> ProfileViewModel { ProfileViewModel(session: session, store: store) }

    func makeProfileEditorViewModel() -> ProfileEditorViewModel { ProfileEditorViewModel(session: session) }

    // MARK: Öğrenci

    func makeCalendarViewModel() -> CalendarViewModel { CalendarViewModel(store: store, session: session) }
    func makeDayTimelineViewModel(day: Date, onlyMine: Bool) -> DayTimelineViewModel {
        DayTimelineViewModel(day: day, onlyMine: onlyMine, store: store)
    }
    func makeEventDetailViewModel(event: ClubEvent) -> EventDetailViewModel {
        EventDetailViewModel(event: event, store: store, session: session)
    }
    func makeConflictChoiceViewModel(event: ClubEvent, clashes: [ClubEvent]) -> ConflictChoiceViewModel {
        ConflictChoiceViewModel(event: event, clashes: clashes, store: store)
    }
    func makeClubsListViewModel() -> ClubsListViewModel { ClubsListViewModel(store: store, session: session) }
    func makeClubDetailViewModel(club: Club) -> ClubDetailViewModel { ClubDetailViewModel(club: club, store: store) }
    func makeJoinFormViewModel(club: Club) -> JoinFormViewModel { JoinFormViewModel(club: club, api: api, session: session) }
    func makeMyQRViewModel() -> MyQRViewModel { MyQRViewModel(api: api, session: session) }
    func makeSelfCheckInViewModel() -> SelfCheckInViewModel { SelfCheckInViewModel(api: api, store: store) }

    // MARK: Kulüp yönetimi

    func makeClubEventsViewModel(clubId: String) -> ClubEventsViewModel {
        ClubEventsViewModel(clubId: clubId, api: api, store: store, session: session)
    }
    func makeEventEditorViewModel(event: ClubEvent) -> EventEditorViewModel { EventEditorViewModel(initial: event, store: store) }
    func makeAttendanceViewModel(event: ClubEvent) -> AttendanceViewModel { AttendanceViewModel(event: event, api: api) }
    func makeStudentScanViewModel(event: ClubEvent, onRecord: @escaping (AttendanceRecord) -> Void) -> StudentScanViewModel {
        StudentScanViewModel(event: event, api: api, onRecord: onRecord)
    }
    func makeEventQRViewModel(event: ClubEvent) -> EventQRViewModel { EventQRViewModel(event: event, api: api) }
    func makeManualCheckInViewModel(event: ClubEvent, onRecord: @escaping (AttendanceRecord) -> Void) -> ManualCheckInViewModel {
        ManualCheckInViewModel(event: event, api: api, onRecord: onRecord)
    }
    func makeClubPageEditorViewModel(clubId: String) -> ClubPageEditorViewModel { ClubPageEditorViewModel(clubId: clubId, store: store) }
    func makeApplicationsViewModel(clubId: String) -> ApplicationsViewModel {
        ApplicationsViewModel(clubId: clubId, api: api, store: store)
    }
}

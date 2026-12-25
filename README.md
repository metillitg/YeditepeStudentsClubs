# Yeditepe Student Clubs

Öğrencilerin tüm kulüplere tek uygulamadan ulaşıp etkinlik takvimini, kulüp açıklamalarını ve kaydolma formlarını görebildiği; kulüplerin de kendi etkinliklerini ve sayfalarını yönetebildiği iOS uygulaması.

- **iOS:** SwiftUI, iOS 17+, Xcode 26 — `YeditepeStudentClubs.xcodeproj`
- **Giriş:** Firebase Authentication (e-posta/şifre)
- **Veritabanı:** MongoDB — iOS doğrudan MongoDB'ye bağlanmaz; `backend/` altındaki Java (Spring Boot) API aracılık eder.

```
iOS uygulaması ──(Firebase ID token)──▶ Spring Boot API ──▶ MongoDB
       │                                    │
       └──── Firebase Auth ◀── token doğrulama (firebase-admin)
```

## Hemen dene (demo modu)

`AppConfig.useDemoServices = true` (varsayılan). Firebase ve sunucu gerekmez; veri bellekte tutulur.

1. `YeditepeStudentClubs.xcodeproj` dosyasını Xcode ile aç, bir simülatör seç, **Run**.
2. Giriş ekranındaki "Demo bilgileri doldur" düğmesini kullan:
   - Öğrenci: `20210001` / `demo1234`
   - Kulüp: `bilgisayar@demo.local` / `demo1234`

İlk açılışta Firebase paketlerinin indirilmesi birkaç dakika sürebilir.

## Özellikler

| | |
|---|---|
| **Öğrenci** | Okul e-postasıyla (isim.soyisim@std.yeditepe.edu.tr) hesap, öğrenci numarası ayrı alan · kulüp listesi, arama, kategori filtresi · kulüp sayfası (açıklama, iletişim, yaklaşan etkinlikler) · kaydolma formu (dış bağlantı veya uygulama içi) · aylık takvim ve yakından uzağa sıralı etkinlik listesi (bitmiş etkinlikler gizli) · kota doluluğu · "Katılacağım" planı · kulübe yaptığı başvuruyu görme ve güncelleme · kulüp: başvuruları CSV olarak dışa aktarma · profil düzenleme · hesap silme |
| **Çakışma** | Takvimde çakışan günler kırmızı uyarıyla işaretlenir · gün görünümünde çakışan etkinlikler yan yana gösterilir · "Bunu seç" ile tercih yapılır, çakışan diğeri plandan çıkar |
| **Kulüp** | Kulüp girişi · etkinlik ekle/düzenle/sil (oluştururken çakışan etkinlikleri anında görür) · kulüp sayfası editörü (açıklama, renk, simge, iletişim) · kaydolma formu: bağlantı **veya** özel sorulu uygulama içi form · gelen başvurular · etkinlik başına katılacak kişi sayısı · isteğe bağlı katılımcı kotası |
| **Yoklama** | Öğrenci kısa ömürlü kişisel QR'ını gösterir, kulüp tarar · kulüp etkinlik QR'ını gösterir, öğrenci tarar (yalnızca etkinlik sürerken) · öğrenci numarasıyla manuel ekleme · katılımcı listesi · hatalı kaydı silme |
| **Genel** | "Kulüp" yalnızca bir organizatör türüdür (`kind`: kulüp, bölüm, üniversite birimi, diğer); aynı takvim/çakışma/yoklama mekanizmaları herhangi bir etkinliğe uygulanır |

## Gerçek kullanım (Firebase + MongoDB)

### 1. Firebase

1. [Firebase Console](https://console.firebase.google.com)'da proje oluştur → **Authentication → Sign-in method → E-posta/Şifre**'yi etkinleştir.
2. Projeye bir **iOS uygulaması** ekle. Bundle ID: `com.yeditepe.studentclubs` (Xcode'daki bundle ID'yi değiştirirsen burayı da eşle).
3. İndirilen `GoogleService-Info.plist` dosyasını `YeditepeStudentClubs/` klasörüne koy (Xcode otomatik pakete ekler).
4. **Proje ayarları → Hizmet hesapları → Yeni özel anahtar oluştur** ile backend için JSON anahtarını indir.

### 2. Backend

Java 17+ (Maven ile) ve bir MongoDB (yerel veya Atlas) gerekir. Backend Spring Boot + MongoDB + Firebase Admin ile yazılıyor; API yolları ve JSON şekilleri iOS'taki `RemoteAPI.swift` ile aynıdır.

Ortam değişkenleri (tam liste: `backend/.env.example`):

```bash
export MONGODB_URI='mongodb://localhost:27017/yeditepe_clubs'
export GOOGLE_APPLICATION_CREDENTIALS='./serviceAccountKey.json'   # Firebase hizmet hesabı anahtarı
export TOKEN_SECRET="$(openssl rand -hex 32)"                      # QR token imzası
export STUDENT_EMAIL_DOMAIN='std.yeditepe.edu.tr'
export REQUIRE_EMAIL_VERIFICATION='true'
```

```bash
cd backend
mvn spring-boot:run         # http://localhost:3000/api/health
```

**IntelliJ IDEA ile:** `File → Open` ile `backend/pom.xml` dosyasını (ya da `backend/` klasörünü) seç → "Open as Project". Çalıştırmak için `ClubsApplication` sınıfının yanındaki ▶ düğmesi; ortam değişkenlerini Run Configuration → Environment variables'a gir. Testler: `mvn test` (MongoDB/Firebase gerekmez).

Kulüp hesapları yönetici uç noktasıyla açılır (`POST /api/admin/clubs`, `X-Admin-Key`); ayrıntı ve katman yapısı için [`backend/README.md`](backend/README.md).

### 3. iOS'u gerçek servislere bağla

`YeditepeStudentClubs/App/AppConfig.swift`:

- `useDemoServices = false`
- `apiBaseURL` → sunucu adresi (gerçek cihazda Mac'inin yerel IP'si; yayında **HTTPS**)
- `studentEmailDomain` → okulun öğrenci e-posta alan adı (**BİDB ile doğrula**)

## Kimlik ve güvenlik tasarımı

- **Öğrenci hesabı = okul e-postası.** Giriş `isim.soyisim@std.yeditepe.edu.tr` ile yapılır (kullanıcı yalnızca `isim.soyisim` yazarsa alan adı eklenir). Sunucu e-postayı istemciden değil **Firebase token'ından** okur, okul alan adı dışındakileri reddeder ve e-postası doğrulanmamış hesaplara veri vermez.
- **Öğrenci numarası kullanıcının beyanıdır.** E-posta numarayı içermediği için numara kayıtta ayrı bir alandan girilir; sunucu bunu okul kayıtlarıyla doğrulayamaz. Numara tekildir (aynı numara ikinci bir hesaba verilmez), ancak biri başkasının numarasını önceden alabilir. Kesin eşleşme gerekiyorsa okuldan öğrenci listesi (veya numarayı veren bir kaynak) alınıp kayıtta karşılaştırılmalı. Yoklamayı kulüp QR ile alıyorsa numara değil hesap esas alınır; manuel numara girişi görevlinin sorumluluğundadır.
- **Roller sunucuda.** Rol ve `clubId` MongoDB'deki kullanıcı kaydından okunur; istemci `clubId` gönderse bile etkinlik her zaman oturumdaki kulübe yazılır. Her kulüp yalnızca kendi etkinlik/başvuru/yoklamasına erişir.
- **QR token'ları kısa ömürlü ve imzalıdır** (HMAC-SHA256): öğrenci QR'ı 60 sn, etkinlik QR'ı 30 sn'lik pencereler. Ekran görüntüsü paylaşılarak uzaktan yoklama verilemez. Manuel numara girişi kulüp görevlisinin sorumluluğundadır.
- Girdiler sunucuda Bean Validation ile doğrulanır (uzunluk, biçim, `http(s)` bağlantı zorunluluğu).
- Kulüp hesapları yönetici tarafından `POST /api/admin/clubs` ile açılır; herkese açık kulüp kaydı yoktur.

## Proje yapısı

### iOS — MVVM

```
YeditepeStudentClubs/
  App/          giriş noktası, AppConfig, AppContainer (bağımlılık kökü; tüm ViewModel'leri üretir)
  Models/       saf veri + iş kuralı: User, Club, Event, Attendance, ClubApplication, ConflictDetector, QRPayload
  Services/     Auth/ (AuthService, FirebaseAuthService) · API/ (ClubsAPI, RemoteAPI, JSON, ServiceError) · Demo/ (DemoBackend)
  Stores/       DataStore — kulüpler/etkinlikler/plan için paylaşılan, gözlemlenebilir önbellek
  Support/      Calendar+App, String+Trimmed, Fmt (tarih biçimleri), StudentNumber (numara doğrulama)
  ViewModels/   Session/ Auth/ Calendar/ Events/ Clubs/ QR/ Profile/ ClubAdmin/ Shared/
  Views/        ViewModel'lerin çizimi; aynı özellik klasörleri + Root/ ve Shared/ (Theme, Components, QR bileşenleri)
```

Kurallar:

- **View** yalnızca çizer ve kullanıcı eylemini ViewModel'e iletir. Servise, `DataStore`'a veya iş kuralına dokunmaz.
- **ViewModel** (`@MainActor @Observable`) ekran durumunu ve eylemlerini tutar; `ClubsAPI` / `AuthService` / `DataStore`'a bağımlıdır, **SwiftUI'yi import etmez** (renkler hex olarak taşınır, görünüm `Color`'a çevirir).
- **Model / Service / Store** katmanında SwiftUI yoktur.
- Görünümler ViewModel'i kendileri kurmaz; `@Environment(AppContainer.self)` üzerinden `container.make…ViewModel()` çağırır, böylece ViewModel'ler sahte `ClubsAPI` ile test edilebilir.

### Backend — katmanlı Spring Boot

```
backend/src/main/java/com/yeditepe/clubs/
  controller/   ince HTTP katmanı (yol, DTO, durum kodu) — iş kuralı yok
  service/      tüm iş kuralları ve yetki kontrolleri
  repository/   Spring Data MongoDB arayüzleri
  domain/       MongoDB belge kayıtları (record) ve enum'lar
  dto/          request/ (doğrulamalı istekler) · response/ (iOS'un beklediği JSON şekilleri)
  security/     Firebase token doğrulama, @CurrentUser / @RequireRole, QR token imzalama
  config/       Spring yapılandırması (Firebase, MVC, saat, ayarlar)
  exception/    ApiException + GlobalExceptionHandler ({"error": "..."} biçimi)
  util/         küçük yardımcılar
```

Ayrıntılar `backend/README.md` içindedir.

Diğer: `Config/` — Info.plist (yerel geliştirme için ATS istisnası).

## Test

```bash
cd backend && mvn test      # 77 test: servisler, QR token'ları, yetki çözücü, API JSON sözleşmesi ({data} zarfı dahil)
```

iOS tarafında şu an ayrı bir test hedefi yok; ViewModel mantığı bellek içi `DemoBackend` ile derlenip koşturularak denendi.

## Bilinen sınırlar / sonraki adımlar

- Backend henüz gerçek bir MongoDB/Firebase ile çalıştırılıp uçtan uca denenmedi (birim ve web-katmanı testleri geçiyor, Spring bağlamı hiç ayağa kaldırılmadı); ilk çalıştırmada küçük düzeltmeler gerekebilir.
- iOS arayüzü simülatörde gözle doğrulanmadı; yalnızca derleme ve ViewModel mantığı denendi.
- Bildirimler (etkinlik hatırlatma, çakışma uyarısı), takvime ekleme (EventKit) ve kulüp başvurularını onaylama/reddetme akışı henüz yok.
- Yayına çıkmadan önce: HTTPS, `Config/Info.plist`'teki yerel ağ istisnasının kaldırılması, App Store için gizlilik bildirimi.

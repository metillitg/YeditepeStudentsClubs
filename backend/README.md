# Yeditepe Student Clubs — Backend (Java / Spring Boot)

iOS uygulamasının REST API'si. **Spring Boot 3 + MongoDB + Firebase Admin SDK** (Java 17+, Maven).
Kimlik doğrulamayı Firebase yapar (iOS uygulaması Firebase Auth ile giriş yapar, ID token'ı `Authorization: Bearer` ile gönderir);
tüm veri MongoDB'de tutulur.

## IntelliJ IDEA ile açma

`File → Open` → bu klasördeki `pom.xml` → **Open as Project**. Maven bağımlılıkları kendiliğinden yüklenir.
Çalıştırma: `ClubsApplication` sınıfının yanındaki ▶ (ortam değişkenlerini Run Configuration'a gir). Testler: Maven → `test` ya da `mvn test`.

## Çalıştırma

Gereksinimler: JDK 17+, Maven 3.9+, MongoDB (yerel veya Atlas), Firebase projesi.

```bash
cp .env.example .env        # değerleri doldurun
set -a; source .env; set +a
mvn spring-boot:run         # http://localhost:3000/api/health
```

iOS tarafında `AppConfig.useDemoServices = false` yapın ve `apiBaseURL`'i bu sunucuya yönlendirin
(gerçek cihazda Mac'inizin yerel IP'si, üretimde HTTPS adresi).

## Swagger (API dokümantasyonu)

Backend çalışırken: **http://localhost:3000/swagger-ui.html** (ham şema: `/v3/api-docs`).

- Korumalı uç noktaları denemek için sağ üstteki **Authorize** düğmesine bir **Firebase ID token** yapıştır (Bearer; başına `Bearer` yazma).
- `POST /api/admin/clubs` için ayrıca **adminKey** alanına `ADMIN_KEY` değerini gir.
- Başarılı yanıtlar çalışma anında `{"data": ...}` zarfına sarılır; Swagger şemalarında zarf görünmez, yalnızca içteki nesne gösterilir.
- Üretimde kapatmak için `SWAGGER_ENABLED=false`.

## Katmanlı yapı

```
src/main/java/com/yeditepe/clubs/
├── ClubsApplication.java        giriş noktası
├── controller/                  HTTP: yol, DTO, durum kodu. İş kuralı YOK, repository'ye dokunmaz.
│   ├── MeController             /me (görüntüle, düzenle, sil), /me/register, /me/qr-token
│   ├── PlanController           /me/plan, PUT /events/{id}/going, /clubs/{id}/going-counts
│   ├── ClubController           /clubs, PUT /clubs/{id}
│   ├── ApplicationController    /clubs/{id}/applications, /applications/me
│   ├── EventController          /events (CRUD)
│   ├── AttendanceController     /events/{id}/attendance | checkin-code | checkin | self-checkin
│   ├── AdminController          POST /admin/clubs
│   └── HealthController         /health
├── service/                     Tüm iş kuralları ve kaynağa özel yetki (AccessPolicy)
│   ├── UserService, AccountService (profil düzenleme, hesap silme), ClubService, JoinFormNormalizer, ApplicationService
│   ├── EventService, PlanService, AttendanceService, AdminClubService
│   └── AccessPolicy             "bu kaynak bu kulübün mü?"
├── repository/                  Spring Data MongoDB arayüzleri
├── domain/                      MongoDB belgeleri (record) + enum'lar (wire değerleri @JsonValue)
├── dto/
│   ├── request/                 Bean Validation'lı istekler
│   └── response/                iOS modellerinin birebir JSON şekli; hepsi `BaseResponse` arayüzünü uygular (ResponseConventionTest zorunlu kılar); küçük parçalar ana kaydın içinde iç içe (ClubResponse.JoinFormResponse vb.)
├── security/
│   ├── AuthInterceptor          Firebase ID token → AuthUser
│   ├── AdminKeyInterceptor      /api/admin/** için X-Admin-Key (ADMIN_KEY yoksa 404)
│   ├── @CurrentUser, @RequireRole + CurrentUserArgumentResolver   rol kontrolü controller sınırında
│   ├── AuthUserArgumentResolver
│   └── QrTokenService           HMAC-SHA256 imzalı kısa ömürlü QR token'ları
├── config/                      AppProperties, FirebaseConfig, WebConfig, TimeConfig (Clock), ResponseEnvelopeAdvice
├── exception/                   ApiException, ErrorMessages (tüm hata metinleri), GlobalExceptionHandler → {"error": "..."}
└── util/                        Texts, StudentNumbers
```

Kurallar:

- Bağımlılık yönü: `controller → service → repository → domain`. Controller repository'yi, servis controller'ı bilmez.
- Rol kontrolü `@RequireRole(UserRole.CLUB)` ile metot üstünde, sahiplik kontrolü (`AccessPolicy`) serviste yapılır; rol ve `clubId` her zaman MongoDB'deki kullanıcı kaydından gelir.
- Entity'ler doğrudan JSON olarak dönmez; her yanıt bir `dto/response` kaydından geçer, böylece iOS sözleşmesi tek yerde.
- Zamana bağlı mantık `Clock` enjekte eder; testlerde sabit saat kullanılır.

## İlk kulüp hesabını oluşturma

Kulüpler kendi kendine kayıt olamaz. `ADMIN_KEY` tanımlıyken:

```bash
curl -X POST http://localhost:3000/api/admin/clubs \
  -H "X-Admin-Key: $ADMIN_KEY" -H "Content-Type: application/json" \
  -d '{"email":"bilgisayar@kulup.example","password":"GucluSifre123","name":"Bilgisayar Topluluğu","kind":"club"}'
```

Firebase kullanıcısını (e-postası doğrulanmış) ve MongoDB'de kulüp + kullanıcı kayıtlarını oluşturur (MongoDB adımı başarısız olursa Firebase kullanıcısı geri alınır).
`kind`: `club | department | university | other` (kulüp dışı organizatörler için de aynı mekanizma).

## Uç noktalar

| Yöntem | Yol | Kim | Açıklama |
|---|---|---|---|
| GET | `/api/health` | herkes | Sağlık kontrolü |
| GET | `/api/me` | giriş yapmış | Profil (kayıtlı değilse 404) |
| POST | `/api/me/register` | giriş yapmış | Öğrenci profili oluştur: `{studentNumber, fullName, department}`; e-posta token'dan, okul alan adında olmalı |
| PUT | `/api/me` | öğrenci | Profili düzenle: `{studentNumber, fullName, department}`; QR yoklamaları ve başvurular da güncellenir |
| DELETE | `/api/me` | giriş yapmış (kulüp hariç) | Hesabı sil: profil, plan, başvurular, QR yoklamaları ve Firebase hesabı. Elle girilen yoklamada numara kalır, ad silinir |
| GET | `/api/me/plan` | öğrenci | "Katılacağım" etkinlik id'leri |
| GET | `/api/me/qr-token` | öğrenci | 60 sn geçerli öğrenci QR token'ı |
| GET | `/api/clubs` | doğrulanmış | Kulüp listesi |
| PUT | `/api/clubs/{id}` | o kulüp | Kulüp sayfası + kaydolma formu |
| POST | `/api/clubs/{id}/applications` | öğrenci | Uygulama içi forma başvuru: `{answers: [{fieldId, value}]}`; tekrar başvuru öncekini günceller |
| GET | `/api/clubs/{id}/applications/me` | öğrenci | Kendi başvurusu (yoksa 404) |
| GET | `/api/clubs/{id}/going-counts` | o kulüp | Etkinlik başına "Katılacağım" sayısı: `{counts: {etkinlikId: sayı}}` |
| GET | `/api/clubs/{id}/applications` | o kulüp | Başvurular |
| GET | `/api/events` | doğrulanmış | Tüm etkinlikler (çakışma tespiti istemcide). Kotalı etkinliklerde `remainingCapacity` kalan yeri verir |
| POST | `/api/events` | kulüp | Etkinlik oluştur (clubId oturumdan) — 201. `capacity` isteğe bağlı kota (boşsa sınırsız) |
| PUT/DELETE | `/api/events/{id}` | etkinliğin kulübü | Güncelle / sil (plan ve yoklama kayıtları da silinir) |
| PUT | `/api/events/{id}/going` | öğrenci | `{"going": true}` plana ekle/çıkar; kota doluysa 409 |
| GET | `/api/events/{id}/attendance` | etkinliğin kulübü | Yoklama listesi |
| DELETE | `/api/events/{id}/attendance/{kayıtId}` | etkinliğin kulübü | Hatalı yoklama kaydını sil |
| GET | `/api/events/{id}/checkin-code` | etkinliğin kulübü | Etkinlik QR token'ı (~30–60 sn geçerli) |
| POST | `/api/events/{id}/checkin` | etkinliğin kulübü | `{"studentToken"}` (QR) veya `{"studentNumber"}` (manuel) |
| POST | `/api/events/{id}/self-checkin` | öğrenci | `{"token"}` etkinlik QR'ı; yalnızca etkinlik sürerken |
| POST | `/api/admin/clubs` | `X-Admin-Key` | Kulüp hesabı oluştur |

## Yanıt biçimi

- **Başarılı:** her gövde `{"data": ...}` zarfındadır (liste için `{"data": [...]}`). Zarf controller'larda kurulmaz; `ResponseEnvelopeAdvice` tek yerden uygular. Gövdesiz yanıtlar (204) zarfsızdır.
- **Hata:** `{"error": "Türkçe mesaj"}` (zarfsız; 400 doğrulama, 401 oturum, 403 yetki, 404, 409 çift kayıt). Metinler `ErrorMessages` içindedir.
- iOS tarafında zarf yalnızca `RemoteAPI.call` içinde açılır.

## Testler

```bash
mvn test
```

MongoDB veya Firebase gerektirmez (servisler Mockito ile, web katmanı standalone MockMvc ile denenir):
`QrTokenServiceTest`, `CurrentUserArgumentResolverTest`, `UserServiceTest`, `EventServiceTest`, `AttendanceServiceTest`,
`JoinFormNormalizerTest`, `ApplicationServiceTest`, `PlanServiceTest`, `AccountServiceTest`, `ApiContractTest` (iOS'un beklediği JSON alan adları, ISO tarihleri, hata gövdesi).
Not: Spring bağlamını gerçek MongoDB/Firebase ile ayağa kaldıran bir entegrasyon testi henüz yok.

IntelliJ'in paketli JDK'sı (25) Mockito'nun ByteBuddy sürümünden yeni olduğundan `pom.xml`'de surefire'a
`-Dnet.bytebuddy.experimental=true` eklendi; JDK 17/21'de zararsızdır.

## Güvenlik notları

- Rol (`student`/`club`) ve kulüp sahipliği yalnızca MongoDB'deki kullanıcı kaydından okunur; istemciye güvenilmez.
- E-posta (`isim.soyisim@STUDENT_EMAIL_DOMAIN`) istemciden değil doğrulanmış Firebase token'ından okunur; başka alan adları reddedilir.
  `REQUIRE_EMAIL_VERIFICATION=true` iken e-postasını doğrulamayan hesaplar veriye erişemez.
- E-posta numarayı içermediği için öğrenci numarası kayıt isteğinde (`POST /api/me/register`, `studentNumber`) istemciden gelir ve okul kayıtlarıyla doğrulanamaz; yalnızca biçimi (8–16 rakam) ve tekilliği denetlenir. Numara, e-postasını doğrulamış hesaba aittir: numarayı tutan hesabın e-postası doğrulanmamışsa (ör. yanlış yazılmış e-posta) o kayıt serbest bırakılır ve numara yeni kayda geçer (`StudentNumberPolicy`); doğrulanmış hesabın numarası devredilmez.
- QR token'ları HMAC-SHA256 ile imzalı ve kısa ömürlüdür. Çok sunuculu kurulumda hepsinde aynı `TOKEN_SECRET` olmalı.
- Hız sınırlama (rate limiting) şu an yok; üretimde bir ters vekil / API geçidi arkasında çalıştırın.
- Üretimde HTTPS arkasında çalıştırın; MongoDB Atlas'ta IP erişim listesi ve kullanıcı yetkilerini kısıtlayın.
- Firebase ID token'ı yerelde doğrulanır (ömrü 1 saat). Anında iptal gerekiyorsa `AuthInterceptor`'da `verifyIdToken(token, true)` kullanın.

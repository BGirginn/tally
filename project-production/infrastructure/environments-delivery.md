# Ortamlar, CI/CD ve imzalama

Durum **uygulama spesifikasyonu** · 2026-12-10 · İş paketleri PR-002, PR-004, PR-024, PR-026 ve PR-028. Bu belge sürüm, erişim ve dağıtım sınırlarını tanımlar. Mevcut [yol haritası](../../project-planning/05-development/development-roadmap.md), [güvenlik tasarımı](../../project-planning/04-architecture/security-architecture.md) ve [yayın stratejisi](../../project-planning/05-development/release-strategy.md) yürürlüktedir.

## Ortam sözleşmesi

| Ortam | Veri ve uç noktalar | İstemci ve yetki | Geçiş |
|---|---|---|---|
| Yerel | Supabase CLI’nin çalıştırdığı yerel PostgreSQL/Auth/Storage, sahte kullanıcı ve sentetik veri, yakalanan SMTP; temiz Drift fixture | `dev`, uygulama kimliğine `.dev`; dev URL/publishable key; push ve analitik kapalı, sahte saat ve ağ enjeksiyonu | PR/yerel komutlar; migration sıfırdan replay; fiziksel cihazda LAN erişimi gerekiyorsa sadece dev profili ve localhost/LAN ayarı |
| Staging | Ayrı Supabase projesi, ayrı SMTP ve FCM/APNs tanımları, sentetik pilot senaryoları; geri yükleme tatbikatı için ayrıca izole hedef | `staging`, `.staging`; ayrı OAuth callback, link origin ve depolar; TestFlight internal/Play internal mümkünse ayrı uygulama kaydı | Ana dala başarılı CI sonrası otomatik şema/işlev dağıtımı ve E2E. Dağıtım kimlik bilgisi bu projeye sınırlı |
| Production | Ayrı Supabase projesi ve DB; Frankfurt **öneri**, aktarım/tedarikçi onayına bağlı; ayrı SMTP, push, hata/olay erişimi | `prod`, kesin paket kimliği kullanıcıya bağlı; store binary aynı prod projesine bağlı; kullanıcı verisi realm ve olay şeması bazında ayrılır | Korumalı onay, exact commit/migration fingerprint, sıralı pipeline. Önce prod adayının kısıtlı mağaza kanalı, sonra aynı imzalı binary ile aşamalı yayın |

Staging ile prod aynı kimlik sunucusunu, APNs/Firebase uygulama kaydını, Sentry projesini, OAuth secret’ını veya Storage bucket’ını paylaşmaz. Staging kopyası için prod verisi kullanılmaz. Restore tatbikatının geçici hedefi ayrı erişim ve yaşam döngüsüne sahiptir. Supabase staging ve prod için aynı bölgeyi öner, bölge seçimini satın alma öncesi veri akışı ve hukuk kararıyla eşleştir. Dev prod endpoint’ini konfigürasyonda kabul etmesin. Uygulama farklı ortamı yanlışlıkla açarsa başlatmada anlaşılır yapılandırma hatası verir. Callback, deep link ve universal/app link tanımlarında yalnız ilgili ortamın kesin origin/host’u bulunur. Üretim Android signing fingerprint'i ile iOS team/app ID, link dosyaları için ayrı kontrol edilir.

| Anahtar | Yeri ve sahibi | Yaşam döngüsü |
|---|---|---|
| `TALLY_ENV`, `SUPABASE_URL`, publishable/anon key, link origin, public crash DSN | Ortam bazlı build girdisi. Mobilde okunabilir, gizli veri içermez | Beklenen host/scheme bağını CI doğrular. Crash anahtarı varsa rate limit ve örnekleme sunucu tarafında |
| Auth/provider secret, SMTP parola, APNs özel anahtarı, Firebase service identity, Supabase secret/service role | Yönetilen platform secret alanı ve onaylı servis kasası. Uygulama bundle’ı, repo, test fixture, log ve artifact dışı | İş başına dar yetki, rotasyon sahibi ve son kullanma envanteri. Kimlik sızarsa iptal, yeni anahtar, etkilenmiş log/iş denetimi |
| Supabase migration kimliği, App Store Connect API anahtarı, Play yayın kimliği | Korumalı CI ortamı veya yerel onaylı makine. Sağlayıcı destekliyorsa kısa ömürlü federasyon | Staging ve prod ayrı, upload rolüyle. Çıktı maskeleme, yayın onayı, işlem kaydı. İmkân varsa Android için federasyon veya dar ve döndürülebilir CI sırrı |
| iOS signing sertifikası ve provision, Android upload keystore + parolalar | Hesap sahibinin güvenli kasası ve şifreli yedek; CI'da geçici keychain/keystore ve iş bitince temizleme | Kayıtlı kurtarma sorumlusu, yılda en az bir imzalama kurtarma denemesi. App signing key, upload key ve API yetkileri ayrı kavramlar |
| Yerel DB ve oturum anahtarı | Platform Keychain/Keystore, hesap başına ayrı anahtar. Ortam kimliği anahtar adının parçası | Hesap değişiminde önbelleği kilitle, önce onaylı yerel gizlilik akışı ve yüklenmemiş kayıt yolu, sonra anahtar temizliği |

Supabase publishable key kimlik yetkisi vermez, tüm tenant kuralları RLS/RPC ile zorunlu. Service role RLS'yi atlayabildiği için yalnız ayrı yetkili görevlerde bulunur. Git geçmişine sızan değeri silmek tek başına yeterli değildir, önce iptal edilir. [Supabase API anahtarları](https://supabase.com/docs/guides/api/api-keys)

## Repo ve pipeline

İlk uygulama işi PR-002’de CI sağlayıcısı seçilir. Öneri özel GitHub deposu ve macOS/Linux runner içeren GitHub Actions, yerel repo kullanılırsa eşdeğer aşamaları aynı komut setiyle çalıştır. Repo açma, bağlantı, ücretli runner ve push ayrıca sahibin seçimidir. Platform sürümlerini kilitle ve değişiklikleri ayrı PR’da doğrula. Flutter sürümü mevcut taban 3.50.2, lockfile saklanır. JDK/AGP/Gradle/Android SDK ve Xcode sürümü o anki iyi build ile CI matrisi olarak sabitlenir. Release yükleme eylemlerini sürüm ve bütünlük bilgisiyle sabitle. PR üzerinde secret verilmez. Dış katkı ve workflow tetikleyicilerine yazma tokenı verilmez.

| Sıra | Girdi | Adım ve kanıt |
|---|---|---|
| 1 | PR, sır içermeyen orta | Dart format check, `flutter analyze`, unit/widget, l10n anahtar denetimi, SBOM/lisans ve bağımlılık taraması, secret taraması. Makine okunur API lint ve sözleşme-diff. PR artefaktları sentetik |
| 2 | PR, Linux ve yerel Supabase | Temp DB’ye önceki snapshot→yeni ve boş→yeni; `supabase db reset`, `supabase test db`, pgTAP negatif üyelik/RLS/idempotency ve eski istemci N-1/N-2. Üretim kimlik bilgisi yok |
| 3 | PR/ana dal, macOS + Android runner | İmzasız iOS Simulator build ve Xcode Runner test, debug Android APK, iki platform Flutter integration test. Üretim dışı Firebase/OAuth fixture ayrıca, gerçek cihaz gate ayrı |
| 4 | Ana dal | Staging drift check ve kilitli expand migration, Edge işlevleri, sentetik uçtan uca, auth callback/deep link, offline ve purge, rollback tatbikatı. Artifacts commit + platform + schema contract + checksum |
| 5 | İmzalı sürüm adayı | Sahip onayı sonrası prod expand ve post-deploy doğrulama. Her platform için tek imzalı, sürüm kodu eşsiz AAB/IPA, semboller ve mapping özel depoda. İlk mağaza kanalı kısıtlı, erişim release gate’e bağlı |
| 6 | Yayın kararı | Kademelendirme, metrik eşiği gözlemi, otomatik durdurma uyarısı; insan yöneticisi onayı olmadan herkese açılmaz. Pipeline dağıtım kaydını hash ve migration listesiyle günceller |

### Komut yüzeyi

Yerel veritabanı yapılandırması ve migration dosyaları repo kökündeki `supabase/` dizininde (`22` migration + `20` pgTAP + `3` shell). Veritabanı CI işi Supabase CLI 3.6.0 ve PostgreSQL 17 kullanır; Flutter CI işi [`.github/workflows/flutter-ci.yml`](../../.github/workflows/flutter-ci.yml) dosyasındadır. Dev seed iki mobil platforma kapalı özellik bayrakları ekler. Kalan Docker/native (`GAP-B01..B05`) ve bulut kurulum (`GAP-C01..C02`) maddeleri [canlı eksik listesinde](../release/missing-items-checklist.md) takip edilir. [Yerel konfigürasyon](../../supabase/config.toml) · [Veritabanı CI](../../.github/workflows/database-tests.yml) · [Flutter CI](../../.github/workflows/flutter-ci.yml)

```sh
# Flutter dizininde
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter test integration_test/mobile_tracking_test.dart -d <device-id>
flutter build ios --simulator --debug
flutter build apk --debug

# Repo kökünde. Docker'da geçici, ağ bağlantısız bir veritabanı kurar.
bash supabase/verify-database.sh

# Korumalı release job, ortam dosyasının yalnız public girdiler taşıdığı önkoşuluyla
flutter build ipa --dart-define-from-file=<public-prod-config.json>
flutter build appbundle --dart-define-from-file=<public-prod-config.json>
```

Yerel doğrulama betiği pgTAP'ı iki yeni veritabanında çalıştırır ve kalıcı PostgreSQL rolleri varken şema çıktılarının eşliğini kontrol eder. Tam Supabase CLI zinciri geçici CI makinesinde çalışır. CLI 3.6.0'ın PostgreSQL portunu bu Mac'te tüm ana makine arayüzlerine bağladığı gözlendi. [Yerel doğrulama](../../supabase/verify-database.sh)

Flavor dosyaları eklendiğinde son iki komuta `--flavor prod` ve simülatör/debug komutlarına uygun `--flavor dev` ekle. Belgede listelenen inşa komutları alan doldurulana kadar şifre veya gerçek proje kimliği taşımaz. Staging/production CLI link’i adım başına temiz runner’da exact project ref ile doğrulanır. Migration geçmişi ve rol/izin farkı yazmaya geçmeden doğrulanır. Supabase Edge işlevleri ve DB SQL migrasyonları ayrı, birbirine uyumlu bir sıralı dağıtım ile yayınlanır. Backend kullanım sınırı değişikliği için staging fixture sözleşmesi zorunlu. [Supabase ortam ve migrasyon rehberi](https://supabase.com/docs/guides/deployment/managing-environments)

## Xcode ve Android Studio doğrulama

10 Aralık 2026 yerel ortamı. Xcode 27.2 ve iOS 27.2 kurulu. `Runner` şeması iPhone 18 Pro simülatöründe debug derlendi, `RunnerTests` ve Flutter kayıt akışı testi geçti. Android Studio Rabbit 3, Flutter ve Dart eklentileri, Studio'nun JBR'si, SDK 35/36, build-tools 36.0.0, NDK 28.2 ve CMake 3.22.1 kuruldu. Android SDK lisansı, kullanıcı onayıyla kabul edildi. `Tally_API_36` emülatöründe debug APK derlendi ve Flutter kayıt akışı testi geçti. Gradle 9.5.0 dağıtımı SHA-256 ile sabitlendi. Android Gradle Plugin'in yerleşik Kotlin derleyicisi etkin. [Xcode ve Android Studio adımları](../../app/README.md) · [Platform kanıtı](../requirement-traceability.md)

iOS App Store Connect’te kesin Bundle ID kayıt; test, dağıtım ve APNs yetkisi ayrı. Android üretim AAB upload sertifikası ile imzalanır ve Play App Signing yapılandırması ayrıca yapılır. Mevcut Gradle’da upload key olmadan release unsigned kalabilir; CI bu binary’yi imza ve beklenen fingerprint denetiminden geçirmeden upload aşamasına sokmaz. Çıktılarda `versionName/versionCode` ve `CFBundleVersion` metadata uyumu ve cihaz install testleri doğrulanır. [Flutter iOS dağıtım](https://docs.flutter.dev/deployment/ios) · [Flutter Android dağıtım](https://docs.flutter.dev/deployment/android)

## Uyumluluk, kurtarma ve ölçek

- Expand göçü yalnız ekle/varsayılan/nullable ile başlar. Dual write gerekiyorsa transaction içinde tek esas değer ve açık sürüm. Backfill küçük, devam edebilir ve uzlaştırma sayacıyla ilerler. Prod ağır indeks oluşturma için lock budget, izleme ve gerekirse transaction dışı concurrent indeks. Contract, aktif N/N-1/N-2 sürümü kullananlar geçtikten, queue boşluğu ve restore doğrulandıktan sonra ayrı migration. Uygulama rollback’inde prod veri geri alınmaz. Backend hatasında feature flag veya ileri düzeltme kullanılır.
- DB erişimini yük altında kısa bağlantılar ve pooler ile yönet. Ölçümde 100/1.000/10.000/100.000 kayıtlı senaryoları, 24 saatlik çevrimdışı yük birikimini, 25 üyeli grup ve grup sayısı dağılımını test et. p95, sorgu planı, cache lag, lock, WAL/disk ve egress ölç. Metrik çıkmadan DB büyüklüğüne göre shard veya mikroservis açma. Önce indeks, sorgu ve sayfalama; sonraki karar kapasite testine dayanır.
- Yedek ve RPO/RTO kararları operasyon belgesinde. Mevcut NFR-7 ifadesindeki sıfır sunucu kaybı ile günlük yedek bir arada garanti edilemez. Beta sahibi, günlük snapshot’ın en kötü yaklaşık 24 saatini kabul eder veya daha sık koruma/PITR seçer ve ölçer. Onaylanan RPO ölçülmeden production gate kapanmaz. [Supabase yedek sınırları](https://supabase.com/docs/guides/platform/backups)
- Sürüm kesintisinde önce dağıtımı durdur, riskli işlemi sunucuda kapat, yerelde kayıt ve güvenli okuma çalışmaya devam etsin. DB restore son çaredir ve silme ledger replay + izin doğrulaması olmadan halka açılmaz.

## Hesaplar, maliyetler ve kullanıcı işlemleri

Erişim ve referans tarihi 2026-12-10. USD fiyatları vergi, kur, bölge ve kullanım farkı hariç. Bu tablo satın alma talimatı veya onayı içermez.

| Kalem | Maliyet ve varsayım | Manuel kullanıcı işlemi/karar ve kanıt |
|---|---|---|
| Supabase kuruluşu + EU projeleri | Yerel dev lisans bedeli yok. Bir Micro prod ile Pro başlangıç yaklaşık **$25/ay**, aynı ücretli kuruluşta ikinci Micro staging ile yaklaşık **$35/ay**, ek kullanım ayrı. 7 günlük PITR eklentisi yaklaşık **$100/ay**; gerekli compute ayrıca kontrol edilir. Free staging tercih edilirse duraklama ve ayrı izolasyon değerlendirilmeli | Sahip kuruluş, parola/2FA, bütçe limiti, region ve veri işleme sözleşmesini onaylar. Pro seçimi, fatura ve staging/prod refs ayrı. [Fiyat](https://supabase.com/pricing) · [Compute](https://supabase.com/docs/guides/platform/manage-your-usage/compute) · [PITR](https://supabase.com/docs/guides/platform/manage-your-usage/point-in-time-recovery) |
| Apple Developer ve App Store Connect | **$99/yıl**, yerel fiyat farklı olabilir | Kişi/kuruluş, sözleşme, ödeme ve gerekli kimlik doğrulaması; App ID, takım, Sign in with Apple, TestFlight, privacy formu, App Review demo hesabı ve dağıtım onayını kullanıcı yapar. [Apple üyelik](https://developer.apple.com/programs/whats-included) |
| Play Console | **$25** bir defa | Hesap tipi/kimlik, Play App Signing, OAuth/debug/release sertifika izleri, gerekli test uygunluğu ve mağaza formları kullanıcıya bağlı. Uygun yeni kişisel hesaplarda ≥12 tester kesintisiz ≥14 gün kapalı test ve ayrıca production başvurusu. [Kayıt](https://support.google.com/googleplay/android-developer/answer/6112435) · [Kapalı test](https://support.google.com/googleplay/android-developer/answer/14151465) |
| Firebase/FCM + APNs | FCM, Firebase’in ücretsiz ürünleri arasında. Ödeme planı, dış servisler ve kullanım izlenir | Ortam bazlı proje, FCM servis kimliği ve Apple tarafında APNs anahtarları; dağıtımdan önce test push. [Firebase fiyatlandırma](https://firebase.google.com/pricing) |
| Alan adı, DNS, SMTP | Sahip ve sağlayıcı seçimine bağlı; fiyat teklifi yok | Marka/alan adı ve işlem e-postası sağlayıcısı seç; SPF, DKIM, DMARC, bounce ve OTP rate limit test et. App Links/Universal Links metadata doğrula |
| Crash/CI/analitik | GitHub Actions standart örnek tarife Linux **$0,006/dk**, macOS **$0,062/dk**; dahil kullanım seçilen plana göre. Crash ve analitik sağlayıcısı ile kotası onaya bağlı. [Runner tarifesi](https://docs.github.com/en/billing/reference/actions-runner-pricing) | Hesap, korumalı ortam, 2FA, saklama/PII sözleşmesi, bütçe uyarısı; yurt dışı veri aktarımı onayı öncesi gerçek olay gönderme |
| Hukuk, cihazlar, mağaza varlıkları, harici güvenlik incelemesi | Teklif ve mevcut donanıma bağlı, doğrulanmamış | TR/EU hukuk görüşü, test cihazları, marka/ikon, erişilebilirlik, destek irtibatı, hesap silme sitesi, pentest ve imzalı teslimat |
| Harici spor/sağlık servisleri | V1.x/V2, sağlayıcı fiyat/sözleşmesi değişken ve çoğu başvuruya bağlı | Politika belgesi ve sağlayıcı anlaşması, kullanım amacı, marka, token saklama, izin, platform review. Ücret veya onay varsayarak başlatma |

Q-01 ekip/zaman, Q-02 bütçe, Q-03 teknoloji, Q-04 hedef pazar, Q-05 hukuk/veri, Q-06 marka ve uygulama sahipliği açık. Önerilen ilk ortam tasarımı hazırlanabilir; hesap açma, ödeme, koşul kabulü, kimlik doğrulama, keystore üretimi/teslimi, yayın, harici danışman veya servis sözleşmesi ve davetler kullanıcı veya yazılı atadığı sorumlu tarafından yürütülür.

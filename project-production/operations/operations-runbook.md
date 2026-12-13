# Üretim operasyonları

**Durum:** Üretim önerisi. Bu belge hesap, servis veya nöbet kurulumu yapıldığını göstermez. Eşikler ve süreler MVP için başlangıç hedefleridir. Alpha günü her rol için isim, erişim ve yedek kişi atanır. [Yayın stratejisi](../../project-planning/05-development/release-strategy.md) · [Test stratejisi](../../project-planning/05-development/testing-strategy.md) · [Güvenlik mimarisi](../../project-planning/04-architecture/security-architecture.md)

## Sorumluluk ve erişim

| Rol | Uygulama görevi | Prod erişimi |
|---|---|---|
| Teknik sorumlu | Yayın, gösterge ve alarm, olay komutası, geri alma | Adına bağlı MFA, süreli ayrıcalık, yapılandırma ve kurtarma. Operasyon ekibine bildirim |
| Destek/Moderasyon sorumlusu | Vaka, ilk inceleme, UGC ve kullanıcı iletişimi | Atanan vakaya bağlı dar kapsam. Grup yönetimi ve platform moderasyonu ayrıdır |
| Veri/gizlilik sorumlusu | Veri talebi, ihlal değerlendirmesi, saklama ve hukuk eşgüdümü | Erişim talebi ve yasal karar kaydına kısıtlı erişim |
| İkincil görevli | Birincil yanıt vermezse devir, yüksek etkili onay | Kullanılan rol ile aynı asgari yetki, süreli ve denetimli |

Dev, staging, prod ayrı hesap/proje, anahtar, telemetri alanı ve konfigürasyon kullanır. Staging sentetik veriyle çalışır. Üretim verisi kontrollü kurtarma tatbikatında yalıtılmış ve süreli erişimle açılır. Servis anahtarları yalnızca sunucu/CI sır depolarında. Acil yükseltme süreli, vaka numarası, gerekçe, işlem izi ve sonrasında iptal içerir. Tek kişi birden fazla rol üstlenirse yüksek etkili işlemin ikinci gözden geçiren kişisi yayından önce atanır.

## Gözlemlenebilirlik

Göstergeler `environment`, `platform`, `build`, `channel` ve kapalı kapsam enumlarıyla ayrılır. Kimlikler metrik etiketi olmaz. Pano sorgusuyla birlikte ölçü, payda, eşik, beklenen gecikme ve sahibi kaydedilir. Düşük trafikte eşik yerine sentetik kontroller ve mutlak hata sayısı devreye girer. “Veri yok” ayrı alarmdır.

| Sinyal | Ölçüm ve kaynak | İlk alarm / eylem |
|---|---|---|
| Crash-free session | Çökmeyen oturum / ölçülebilir oturum, build/platform, 24 sa. SDK seçimi Sentry veya Crashlytics, Beta'dan önce onay | <%99 ve ≥200 oturumda yayın durdur. Düşük trafikte aynı problemden 30 dk içinde ≥3 çökme → triage |
| Sync teknik hata | Sunucuya ulaşan benzersiz kayıt işlemleri içinde terminal teknik hata oranı, 15 dk. Normal çevrimdışı bekleme, doğrulama reddi, çakışma ayrı sayılır | >%2 ve ≥50 işlem, ardışık iki pencere → olay. Kuyruk ölçüsüyle birlikte incele |
| Sync birikimi | Bağlantısı geri gelmiş ölçülebilir istemcide en eski onaylanmamış işlem, p95, 15 dk | >5 dk veya sentetik kayda 3 ardışık ACK yok → senkron iş akışı |
| Yerel yazım | Kaydet → yerel commit süresi, fiziksel cihaz protokolü ve ölçülebilir örnekleme | p95 ≥300 ms ve ≥50 örnek → performans incelemesi. Fiziksel ölçüm ayrı yayın kanıtı |
| API ve DB | 5xx/timeout / istek, p95 rota sınıfı, DB kaynak kullanımı | >%2 hata, ≥50 istek, 2 × 5 dk veya 3 ardışık sentetik hata → olay |
| Yetki ve izolasyon | Sentetik iki hesap/iki grup ACL testi, ayrı admin/audit sinyali | Bir doğrulanmış yetkisiz okuma/yazma veya erişim anomalisinde SEV0, yayını durdur |
| Auth | Sağlayıcıya göre teknik hata / giriş denemesi. Yanlış OTP ve iptal ayrı | >%5 ve ≥30 deneme, 15 dk veya sentetik sağlayıcı kontrolü 3 kez → auth sorumlusu |
| Kritik arka plan işleri | Push, dışa aktarma, silme ve moderasyon kuyruğunda yaş, başarısız iş, tekrar deneme | Dışa aktar/silme işi >60 dk veya 3 ardışık teknik hata → teknik ve veri sorumlusu. Push ayrı |
| Yedek | Son doğrulanmış yedek yaşı, boyut özeti, manifest/checksum ve restore tatbikatı | Günlük plan yaşı >26 sa veya başarısız bütünlük kontrolü → SEV1, tekrar ve doğrula |
| Moderasyon | Sınıf başına açık vaka yaşı, ilk yanıt gecikmesi | P0 >1 sa, P1 >1 iş günü ve P2 >2 iş günü → ikincil görevli |

Alpha öncesi staging'de alarm üret, kanala ulaştığını ve kişiye düştüğünü kaydet. Pilot kullanıcıya açıkken alarm kanalları ve görevli kişi günlük kontrol edilir. Acil kapsama sağlanamıyorsa pilot kayıt koşulları ve açılacak grup özellikleri yayın kararında daraltılır.

## Yapılandırılmış kayıt ve gizlilik

Operasyon log yöntemi sabit şema, alan izin listesi ve test fixture kullanır. HTTP istemci/sunucu ayrıntılı body/header logları, otomatik SDK ekran görüntüsü, ekran kaydı, ağ breadcrumb ve kullanıcı profili gönderimi varsayılan kapalı. Crash araçları ancak ayıklama testi geçince açılır.

| Katman | İzin verilen veri | Başlangıç saklama / erişim |
|---|---|---|
| İstemci hata/perf | UTC, seviye, `operation`, sabit `error_code`, rota şablonu, build, OS ana sürüm, gecikme dilimi, rastgele istek korelasyonu | 14 gün öneri, teknik rol. Temizlenmiş stack frame ve sembol sürümü |
| Sunucu ve iş kuyruğu | UTC, `environment`, rastgele `request_id`, RPC/iş sınıfı, sonuç, gecikme ve boyut dilimleri, retry ordinal | Uygulama/DB log 7 gün başlangıç, teknik rol. Sağlayıcı paneli ve ayarları staging'de kanıtlanır |
| Güvenlik denetimi | Olay, UTC, kimliği erişim kısıtlı işlem faili/hedefi, rol, maskeli kapsam, sonuç, vaka referansı | 90 gün öneri, dar rol ve denetlenen erişim. Giriş/silme/dışa aktarım/rol/moderasyon/flag işlemleri |
| Destek ve moderasyon | Vaka kategorisi, başvuranın sağladığı iletişim, erişim kontrollü kanıt, karar | Kapandıktan sonra 30 gün öneri, veri sorumlusu istisnayı süreli onaylar |
| Ürün analitiği | Olay kayıt defterindeki izinli şema | Ham 30 gün, toplulaştırılmış 90 gün öneri. [Olay kayıt defteri](analytics-event-registry.md) |

Log/analitiğe e-posta, ad, grup veya takip adı, davet/OTP/oturum token'ı, auth header, IP/konum, cihaz reklam kimliği, ölçüm değerleri/serbest metin, push payload ve imzalı URL yazılmaz. Denetim kimliği iç erişimle ayrı tutulur. Hata ayıklamada raw exception veya kullanıcı veri ekranı kopyalanmaz. Kullanıcı destek tanısı göndermeden önce alanlar görünür ve ayrı izin alınır. Canary sentetik PII fixture'ı SDK'ya teslim edilen ve sağlayıcıda görülen örnekleri tarar. Sağlayıcı, bölge, işleme sözleşmesi ve saklama ayarı prod öncesi veri sorumlusu onayına bağlıdır. Süre dolumu işinin çalıştığı test edilir.

## Feature flags ve uzak yapılandırma

Konfigürasyon dev/staging/prod ayrı doküman. Backend sahibi sürümlü ve tipli şema yayınlar. Her anahtar için sahip, varsayılan, kapsama, onay kaydı, son tarih, geri alma etkisi ve test yazılır. RLS, üyelik, gizlilik, engelleme, koşullar/rıza veya sunucu değerlendirmesi bayrakla gevşetilemez.

| Anahtar | Varsayılan | Davranış |
|---|---|---|
| `group_sharing_write_enabled` | Kapalı | Açılış önkoşulu izin testleri ve pilot onayı. Sunucu kapatınca yeni paylaşım bekletilir, kişisel kayıt ve mevcut paylaşımı geri alma kullanılabilir |
| `group_feed_enabled` | Kapalı | Kapalıysa yeni akış yüzeyi ve önizlemeler gizlenir. Rapor/engelle ve destek yolu erişilebilir kalır |
| `reactions_enabled` | Kapalı | Kapalı beta, üyelik ve moderasyon kontrolleri ayrıca uygulanır |
| `push_delivery_enabled` | Kapalı | Sunucu gönderimi durur, izinler yeniden kullanılmaz; gelen kutusu kendi kurallarını sürdürür |
| `analytics_collection_enabled` | Kapalı | Onaylı gizlilik tercihine ek kill switch. Bilinmiyor veya stale ise toplama durur |
| `min_supported_build` | Sistem başlangıcında zorunlu eşik yok | Platform ve dağıtım kanalı bazında. Eski istemciye üst sürüm yolu sağlanır. Uyumlu olunca yerel kayıt, güvenli outbox ve gizlilik/destek yolları erişilebilir kalır |
| `maintenance_mode` | Kapalı | Sunucuda değişiklikleri kısıtlar. İstemci çevrimdışı yerel kaydı korur, sonucu bekliyor gösterir |

İstemci başlangıçta ve foreground dönüşünde doğrulanmış şema çeker. Uyumlu son değer arka planda en çok 15 dk kullanılır. Süresi dolan/eksik/bilinmeyen konfigürasyonda riskli uzaktan işlem kapalı, temel yerel kayıt açık. Client zarfı `version`, `fetched_at`, `expires_at`, `platform`, `channel` taşır. Sunucu kill switch'i bağımsız uygular. Önce staging → ekip → pilot → %10 → %50 → %100, yalnız uygun özellikte ve yeterli gözlemde. Kohort sunucuda sabitlenir, analitiğe kimlik yazılmaz. Bir izin ihlali, crash/sync eşiği aşımı veya konfigürasyon hatası kademeyi durdurur. Geri alma önceki doğrulanmış konfigürasyon veya yetkili kapama, canary doğrulama, değişiklik kaydı ve sonrasında geri açma kararı içerir.

## Destek, moderasyon ve yönetim

MVP özel grup, kullanıcı koşullarının kabulü, içerik kuralları, sunucuda oran sınırı ve onaylı uygunsuz içerik filtresi, uygulama içi şikâyet/engelle ve yayınlanmış destek iletişimi. Grup adı, profil adı, avatar ve paylaşılan içerik giriş noktaları filtre kapsamına alınır. Filtrenin hatalı pozitifleri için destek yolu bulunur. İlk gerçek kullanıcıdan önce rapor işleyicisi ve müdahale yapılandırılır. Apple §1.2 filtre, rapor/yanıt, engelleme, iletişimi kapsar. Google Play UGC kuralları koşul kabulü ve uygun sürekli moderasyonu kapsar. İnceleme gününde tekrar doğrula. [Apple App Review Guidelines](https://developer.apple.com/app-store/review/guidelines/#user-generated-content) · [Google Play UGC politikası](https://support.google.com/googleplay/android-developer/answer/9876937)

1. **Al:** Akış/kayıt/üye menüsünden rapor. Hedef bağlam ve kapalı gerekçe, isteğe bağlı sınırlı yorum. Gönderim idempotent. Raporlayan kişi alındı ve vaka durumunu görür. Hedefe raporlayan bilgisi gösterilmez.
2. **Önceliklendir:** P0 acil kişi güvenliği veya aktif ciddi ifşa, ≤1 saat ilk triage hedefi. P1 taciz, tehdit dışı ciddi ihlal veya seri kötüye kullanım, ≤1 iş günü. P2 spam/diğer, ≤2 iş günü. Acil durumda atanan kişi ve yedek aynı anda uyarılır.
3. **İncele:** MVP'de dahili vaka kuyruğu ve rol kısıtlı denetimli yönetim işlemleri. Hedef ve asgari kanıt vaka bağlamında açılır. Yetkili grup owner/admin, üyelik ve grup ayarlarını kapsamı içinde yönetir. Platform destek rolü ayrı ve vaka sınırlıdır.
4. **Uygula:** Durum `received → triaged → in_review → resolved / dismissed`, itirazla `reopened`. Karar kodu `no_violation / hide_content / restrict_user / suspend_user / escalate`. Her işlem işlem faili, gerekçe, UTC, süre, önceki durum, vaka ID ve geri alma kaydı tutar. Kalıcı hesap yaptırımı ikinci göz onayı, acil geçici gizleme sonradan inceleme. Rapor konusu başka grup verisi açmaz.
5. **Kapat:** Raporlayana genel süreç sonucu, yaptırım uygulanan kullanıcıya ihlal kategorisi ve itiraz kanalı. İtirazı mümkünse farklı yetkili inceler. Engelleme akış/sıralama görünümünü hemen kısıtlar, grup toplamı sosyal motor kuralına göre ayrı hesaplanır. Profil ve ilgili rota izinleri tekrar kontrol edilir.
6. **V1:** Tam admin paneli ve ayrı moderatör rolü, atama/arama/filtre, SLA görünümü, vaka geçmişi, eylem ve itiraz, gözden geçirme ve denetim. Hesap taklidi ve serbest kayıt taraması panel kapsamına girmez. V2 açık gruplar kendi yaş/güvenlik ve operasyon kapasitesi kapısıyla açılır.

Destek ayrı kanal. Uygulama içi “Sorun bildir” ve yayınlanan destek adresi aynı vaka sistemine gider. Hesap, senkron ve gizlilik kategorileri ayrılır. Veri talebi uygulama içi yeniden doğrulama kanalına yönlendirilir. E-posta ile OTP veya hesap sırrı istenmez. Uçtan uca kanıt, iki pilot deneme vakası, bir engelleme/itiraz ve bir erişim reddi için tutulur. [Sosyal motor](../../project-planning/04-architecture/social-engine.md) · [Yol haritası](../../project-planning/05-development/development-roadmap.md)

## Olay yönetimi

| Sınıf | Örnek | İlk müdahale hedefi |
|---|---|---|
| SEV0 | Doğrulanmış gruplar arası ifşa, veri kaybı, aktif güvenlik olayı | 15 dk alındı, birincil ve yedek. Olay komutası ve gizlilik sorumlusu |
| SEV1 | Üretimde giriş/senkron ciddi aksama, yedek doğrulama başarısız | 30 dk alındı, etki sınırı ve geçici çözüm |
| SEV2 | Kısmi bozulma, performans, tek cihaz sürümü | İlk iş günü inceleme ve iş kaydı |

1. **Aç:** UTC başlangıç, sürüm/ortam, etki, sahip, SEV ve sonraki durum paylaşımı. Vaka içine PII veya erişim belirteci eklenmez.
2. **Sınırla:** İlgili rollout durur, gerekirse sunucu bayrağı kapatılır/iş kuyruğu durur. Yerel kayıt/outbox korunur. Erişimi sınırlı olay delili ve istek korelasyonu korunur. Üretim geri yükleme için etki ve yetkili onay gerekir.
3. **Doğrula:** Sentetik hesapla durumu yeniden ölç, yeni kullanıcı etkisini ve önceki yazımların durumunu belirle. RLS ve iki hesap/iki grup testi güvenlik olayında zorunlu. Veri sorumlusu ve hukuk gerçek bildirim yükümlülüğünü, zamanını ve metnini doğrular.
4. **Geri getir:** Eski uyumlu servis/konfigürasyon veya onaylı veri kurtarma. Canarya grubunda izin, kayıt/ACK ve kritik iş kontrolleri. Alarm metrikleri ≥30 dk sağlıklı ve kuyruk oturduğunda kademeli aç.
5. **Kapat:** Son etki penceresi, zaman çizelgesi, kullanıcı iletişimi ve düzeltmelerin sahipleri belgelenir. SEV0/1 için 5 iş günü içinde olay incelemesi hedeflenir. Tatbikatta gerçek kullanıcı verisi açılmaz.

## Yedek ve geri yükleme

Önerilen MVP hedefi sunucu tarafından onaylanmış Postgres işlemleri için **RPO ≤24 saat**, **RTO ≤4 saat**. RPO son sağlıklı geri yükleme noktasından kayba açık aralık, RTO olay ilanından doğrulanmış temel hizmete dönüşe kadar. Günlük yedek alınması tek başına RPO veya RTO garantisi vermez. Sunucuya ulaşmamış kayıtlar cihazın yerel outbox’ında kalır ve yedek kapsamına ancak sunucu onayından sonra girer. Cihaz kaybında senkronlanmamış yerel yazımlar için kurtarma hedefi yoktur. Sağlayıcı planı ve gerçek ölçüm ilk pilot öncesi doğrulanır. DB otomatik yedeğiyle birlikte ayrı yetkili ve şifreli kurtarma kopyası, özel Storage nesneleri için ayrı manifest/sürüm/kopya, erişim ve geri yükleme testleri planlanır. Supabase DB yedeğinin Storage nesne baytlarını kapsamadığı, custom rol parolaları için ayrı işlem gerekebildiği sağlayıcı dokümanında belirtilir. PITR kararı maliyet ve tatbikat sonucuna bağlı. [Supabase yedek belgeleri](https://supabase.com/docs/guides/platform/backups)

- **Envanter:** DB, Auth kullanıcıları, Storage nesneleri, migrasyon versiyonu, Edge/cron konfigürasyonu, sır referansları, push/export ve silme durumu, çalışma zamanı bayrakları. Sırlar kendi kasasında ayrı. Geçici dışa aktarma çıktıları yeniden üretilir. Her kopyada UTC, kapsam, checksum/manifest ve saklama süresi.
- **Tatbikat:** İlk pilot öncesi ve üç ayda bir. Üretimi etkilemeyen yalıtılmış ortam seç. Erişimleri kısıtla; push/e-posta/webhook/cron'u kapat. Hedef UTC ve manifesti kaydet, veritabanı ve gereken Storage nesnelerini geri getir. Roller/politikalar, temel Auth, sayım ve tutarlılık, rollup = ham veri, iki hesap/iki grup ve nesne yetkileri geçer.
- **Silme ve senkron:** Geri yükleme noktasından sonraki silme/erişim iptali kararları, kontrollü bağımsız kurtarma kaydından servisi açmadan önce yeniden uygulanır. Geri gelen imzalı bağlantılar ve oturumlar yeniden değerlendirilir. Sync imleci eski DB ile çakışırsa kapsamlı yeniden pull/epoch yenileme tasarlanır. İstemci outbox yeniden oynatmasında idempotent işlem, sıfır mükerrer ve ölçülen veri kaybı raporu zorunlu.
- **Gerçek olay:** Mevcut durumdan güvenli kopya, yazma dondurma, hedef zaman ve etki listesi, onaylı geri yükleme. İzin ve canary testleri ardından okuma/yazma ve arka plan işleri aşamalı açılır. Tatbikat ortamı, süreli erişimler ve kopyalar kapanışta temizlenir.
- **Kanıt:** Tatbikat tarihi, kaynak/hedef takma adı, manifest doğrulaması, ölçülen RPO/RTO, ACL/nesne/senkron sonuçları ve sahipli düzeltme kaydı. İlk tatbikat veya kritik güvenlik maddesi başarısızsa yayın geçidi kapanır.

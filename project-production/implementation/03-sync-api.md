# Senkronizasyon ve API

Implementasyon sözleşmesi [openapi.json](openapi.json). Tally HTTP yüzeyi `/v1`, iş kuralları Postgres RPC `*_v1` içinde; API katmanı (önerilen tek ince Edge adaptörü) gateway hatalarını, istek doğrulamayı ve HTTP/JSON eşlemesini yönetir. Supabase Auth Apple/Google/OTP, token alma ve refresh işlemlerini sağlar. API yüzeyi mevcut [taslak RPC'leri](../../project-planning/04-architecture/api-design.md) gruplar, sync ve hesap işlemleri olarak korur. Ham CRUD, iş kuralı ve rollup yolunu atlamasın.

## Kimlik, sürüm ve hata

- `Authorization: Bearer <user access JWT>`. Kullanıcı UUID'si her katmanda doğrulanmış `sub`. URL veya body'de gelen üyelik/rol bilgisi yetki kanıtı değildir. Issuer, audience, expiry doğrulanır. Supabase'e SDK ile erişen istemci yalnız publishable key kullanır; servis/secret key yalnız izole iş süreçlerinde. [Supabase API anahtarları](https://supabase.com/docs/guides/getting-started/api-keys).
- Flutter başlangıçta cache-first, auth halini ve `GET /v1/config` ile minimum build/protokolü kontrol eder. Minimum altı için yerel kişisel veri ve taslak korunur, sync askıya alınır ve güncelleme sunulur. `/v1` içinde anlam değiştiren enum/alan davranışı yok. Yeni alanlar önce geriye uyumlu adaptör, sonra tüketici. Veri biçimi kırılırsa `/v2` ve desteklenen önceki sürüm birlikte çalışır.
- `error {code,message_key,request_id,field?,retryable,details?}`. İstemci hata mesajını locale anahtarından üretir. Hassas ayrıntı veya diğer hesabın nesnesi error'a taşınmaz. Kimlik doğrulama 401, izin 403, görünmeyen scope 404, çakışma 409, cursor retention 410, gövde sınırı 413, kural 422, güncelleme 426, limit 429, geçici servis 503. 429/503 varsa `Retry-After` saniyeleri alınır. `sync/push` HTTP 200, onarılamayan tek satır hatalarını satır sonucu içerir ve geri kalan geçerli satırları işler.
- Cihaz ID'si hesaba kayıtlı rastgele UUID, cihaz bilgisi hız politikası ve izleme içindir. Hipotez limitler: push batch en çok 50 mutasyon ve 256 KiB, 120 yeni mutasyon/dakika/hesap, pull 1–200 hareket, davet 10 deneme/saat, kullanıcı ve IP ayrı sayaç. Zaten işlenmiş receipt tekrarına ücret yok; farklı payload aynı kimlik 409/terminal item hatası. IP loglanmadan kısa ömürlü sınırlayıcı anahtarda tutulabilir.

## Yerel model ve gönderim

1. Kişisel komut aynı Drift transaction'da projection, `outbox(local_order, op_id, entity_id, entity_type, base_rev, depends_on[], payload, state, attempts, next_attempt_at)` ve yerel metriği günceller. Girdi/değişiklik UUID, istemci zamanından bağımsız `local_order`. Her `op_id` bir niyeti gösterir, credential değişimi kimliği değiştirmez.
2. Outbox sıra ve bağımlılığa göre gönderir: tracker ve metrik → entry → bağımsız share; goal tracker/metric'ten sonra. Create için `base_revision=0`. Sonraki aynı entity komutlarını yalnız öncekinin revision sonucu bilindiğinde oluşturulan tam wire gövdesiyle gönder. Ağ sınırına çıkmış op, aynı body ve op ID ile yeniden yollanır. Henüz hiç gönderilmemiş create+edit daraltılabilir; create+delete ikisi de yerel ve kesin gönderilmemişse iptal olur. Sunucuda kabulü belirsiz create silinecekse önce receipt, sonra ayrı delete.
3. Tek kullanıcı sync worker, app start/resume, bağlantı dönüşü, outbox insert ve elle retry ile çalışır. Refresh singleflight. HTTP timeout/5xx/ağ için jitter'lı 1, 2, 4… saniye (öneri tavan 5 dk), 429 Retry-After, 401 token yenileme, 426 min build. Sıra garantisini bozmadan bağımsız varlıklar devam eder. Mobil platform arka plan tetiklemesi best effort; kuyruk bir sonraki foreground'da rahatlatılır.
4. Push backend `auth.uid` ve account/device yuvası doğrular. Hız ve boyut kontrolünden sonra payload ve mevcut paylaşım referanslarından muhtemel grup kapsamlarını çıkar. [Fiziksel kilit sırasına](02-data-migrations.md#fiziksel-kurallar) uy: grup/erişim başları → kullanıcı `sync_heads` → bucket'lar, her küme sabit sıralı. Kilit altındaki doğrulamada beklenmeyen yeni kapsam görülürse işlemi geri al ve güncel planla baştan dene. İstemci tarafından bildirilen kapsam yetki değildir. Mutasyonları bağımlılık sırasıyla işle. PL/pgSQL'de beklenen satır hatası için iç `BEGIN … EXCEPTION … END` bloklarıyla alt işlem kullan; RPC içinde SQL `SAVEPOINT` sözdizimi kullanma. `sync_receipts` canonical JSON hash ve orijinal sonuç referansını saklar; validasyon/çakışma seviyesinde terminal receipt oluşturulur. Geçici altyapı/dependency bekleme hatalarında kalıcı receipt yok. Beklenmeyen SQL hatası tüm transaction’ı geri alır.
5. Her commit'te entity değerlerinin, revision artışının, hesaplanan etkilenen bucket ve tombstone’un, receipt'in ve change mesajının atomik yazılması gerekir. `updated_at` tanı amaçlı. Aynı kullanıcıya ayrı thread'lerde ayrılmış global sequence kullanma; baş satırı kilidi sonraki `seq` aralığının daha erken commit olmasını önler. Hareket seq ondalık metin ve read cursor sunucu tarafından imzalanmış opak değer. Client revision/seq'yi JS Number'a çevirmemeli.
6. `applied` sonucu shadow revision'ı günceller ve kuyruk op’unu kapatır. `conflict` ayrıca kullanıcı revizyonu taslağını tutar, `rejected` nedeni görünür; `deferred` bağımlılık tamamlanana kadar tekrar kuyruğa alır. Push receipt'i pull cursor'ı ilerletmez. Pull ve local pending çakıştığında remote shadow güncellenir; yerel editör taslağı saklanır.

## Pull, başlangıç snapshot ve erişim iptali

- Pull yalnız kendi tracker, entry, goal ve özel share intent/projection hareketlerini verir. Grup içeriği için yalnız grup erişim epoch iptali ve güvenli tanım değişimi sinyalleri. Başka üyelerin ham entry/value veya aggregate süresi dolan geçmişi sync geçmişine konmaz.
- `GET /v1/sync/pull?cursor=…&limit=…`: cursor ilk zamanda account/snapshot watermark, takip eden taleplerde son **taranan** hareket. Sunucu her istekte yetkiyi yeniden denetler. Query `seq > lo AND seq <= high` sıralı, `next_cursor` son taranan seq; filtrelenmiş sayfa istemciyi kilitlemez. Önceki commit'te elde edilen cursor ve retention floor arasında boşluk 410. `high` her pull için tutarlı read transaction'da; sonraki pull daha yüksek commit'leri görür. Local apply + cursor save tek transaction. Upsert sadece yüksek revision. Tombstone varsa eşit/az revision tekrar yaratamaz.
- İlk cihaz ve `cursor_expired` için `POST /v1/sync/snapshots` opak kısa ömürlü snapshot ve `GET /v1/sync/snapshots/{snapshot_id}` sayfaları. Tutarlı snapshot aynı transaction'da alınan `base_seq` ve immutable sıralı kişisel veri staging'den servis edilir. Sayfalama token'ı hesaba/snapshot'a bağlıdır. Süre dolarsa stage atılır, istek yeni session ile yeniden başlar. Üyelik izinleri ayrıca yeniden değerlendirilir. Final sayfa ayrı shadow'a yüklenen kişisel veriyi ve tail imlecini atomik etkinleştirir; yerel outbox taslakları üzerine tekrar uygulanır. Eski outbox receipt ufku dışındaysa önce canonical shadow ile karşılaştır, sonra aynı entity ID ve yeni explicit onay ile rebase; hiçbir queued delete tersine çevrilmez.
- Grup erişiminde `access_epoch`, membership/tracker projection ve `lease_until`. Grup feed/leaderboard/özet yanıtları hem yeniden yetki kontrolü hem scope/epoch bilgisi taşır. Grup verisi için öneri yalnız process belleğinde, en çok 5 dk yetki lease; offline süresi dolunca ekran erişim isteği gösterir. Logout, cihaz unlink, `scope_revoked` veya epoch değişiminde bellek/projection cache temizle. Ağ yokken iptalin anında cihazda bilinmesi mümkün değildir; kısa lease ve kalıcı grup içeriği olmaması maruziyeti sınırlar.
- Oturum callback'i ile yeni hesap açılırken eski çalışanın sonuçlarını drop et. Cursor, snapshot, conflict ve outbox hesabın yerel DB kapsamındadır.

P05 SQL uygulaması hesap ve cihaz sahipliğini doğrular. Başlangıç kopyası on dakika geçerlidir. Snapshot sayfası iptal edilen paylaşım niyetini gizler. Kişisel pull, canlı kaydın revizyonu artık eşleşmiyorsa eski upsert'i atlar ve taranan sırayı yine ilerletir. SQL okuma fonksiyonları özel şemadadır. Özel taşıma sorguları HMAC-SHA-256 ile imzalanmış opak imleç döndürür. İmza hesap, cihaz, kullanım amacı ve gerekiyorsa snapshot ID'sine bağlıdır. Pull imleci en çok 90 gün geçerlidir ve değişiklik saklama tabanı daha erken sona erdirebilir. Snapshot sayfa imleci oturumla birlikte sona erer. Anahtar her ortamda veritabanında rastgele üretilir. Rotasyon önceki anahtarı en çok 90 gün doğrulama için bırakır. /v1 HTTP adaptörü, anahtar rotasyonu işletimi ve istemci entegrasyonu bekliyor. [Kurtarma testleri](../../supabase/tests/sync_snapshot.sql) · [İmleç testleri](../../supabase/tests/sync_cursor.sql)

P06'nın okuma RPC'leri `tally_api.sync_register_device_v1`, `sync_revoke_device_v1`, `sync_begin_snapshot_v1`, `sync_snapshot_page_v1` ve `sync_pull_v1` olarak çağrılır. PostgREST POST istekleri `Content-Profile: tally_api` ve Supabase kullanıcı JWT'si kullanır. Başarılı okuma ve hazırlama yanıtına `Cache-Control: private, no-store` eklenir. /v1 adaptörü aynı politikayı hata yanıtlarına da uygulamalı ve SQL hatalarını OpenAPI gövdesine çevirmelidir. Doğrudan RPC, sunucu tarafındaki kapalı varsayılan rollout kontrolüne uyar. [RPC migration](../../supabase/migrations/20261211100000_sync_read_rpc.sql) · [HTTP smoke](../../supabase/tests/sync_read_postgrest.sh)

Yerel HTTP kontrolü `TALLY_TEST_POSTGREST=1 bash supabase/verify-database.sh` ile çalışır. Sentetik JWT, sabitlenmiş PostgREST imajı ve host'a port açmayan geçici Docker ortamı kullanır.

Kayıt yazma işleri için `tally_api.sync_push_entries_v1(device_id, mutations)` toplu sonucu üretir. RPC yalnız entry upsert ve delete zarfını kabul eder. Üst sınır iki platformun sunucu yapılandırmasındaki daha küçük değerdir ve en çok 50 mutasyondur. Veritabanı JSONB gövdesini 256 KiB ile sınırlar. /v1 adaptörü ham HTTP gövdesine de sınır uygulamalıdır. Takip listesi, hedef ve paylaşım işlemleri tam /v1 push kapsamı için sıradadır. [Push migration](../../supabase/migrations/20261211101000_sync_entry_push_rpc.sql) · [Push pgTAP](../../supabase/tests/sync_push_rpc.sql)

## Çakışma politikası

| Durum | Nihai sonuç |
|---|---|
| Aynı op ID + aynı body tekrarı | İlk receipt sonucu, hiçbir ek güncelleme veya rollup yok. |
| Aynı op ID + farklı body | `idempotency_mismatch`; yeni niyet için yeni ID; eski payload geçersiz kılınmaz. |
| Aynı entry iki cihazda edit | İlk geçerli base revision commit; sonrakine `version_conflict`. İstemci yeni sunucu sürümü ile taslağı yan yana gösterir; “Benim düzenlememi kaydet” yeni op oluşturur. |
| Edit ile silme yarışıyor | Silme baskın (sahip/yasal revision koşulu). DELETE stale base'de de aynı ID’nin son canlı revision’ını tombstone'a çevirir; paylaşımlar kapatılır. Edit tombstone'u açmaz. Yeni kayıt ayrı kullanıcı fiili ile yeni kimlik. |
| İki silme | Tombstone revision aynı; ikinci delete idempotent ve yeni değişiklik üretmez. |
| Share eski membership epoch ile | Kayıt kişisel kalır. `scope_revoked`/rejected; yeni üyelik açılırsa yeniden kullanıcı tercihi. |
| Metrik tanımı değişti | Eski değer DTO tanım ID'yi korur. Arşiv/uyumsuz config durumunda conflict taslağı yeni tanıma açık kullanıcı eşlemesi ister. |
| Group share/unshare iki cihaz | `unshare` baskın. Tekrar share için son tombstone revision ve güncel epoch ile yeni onay. |

Planlama sistem mimarisindeki entry LWW yerine explicit stale edit politikası önerilir; kayıt tek hesaplı olsa da iki offline cihaz aynı değeri düzenleyebilir. Otomatik LWW sessiz veri kaybı yaratır. Delete'i ayrı bir yetkili niyet olarak koru.

## Endpoint ve doğrulama kapsamı

| Alan | Sözleşme yolları ve DB davranışı |
|---|---|
| Bootstrap/Auth | `GET /v1/config`, `GET /v1/me`, `PATCH /v1/me`. Sağlayıcı sign-in/OTP SDK'da, `GET /v1/me` yalnız Tally profili. |
| Offline writes | `POST /v1/sync/push`, `GET /v1/sync/pull`, snapshot start/read. Kişisel tracker+metric, entry+values, goal ve share ayrı komutlar. |
| Grup | `POST /v1/groups`, group patch, invite/join/leave, member role/transfer, tracker ve participation. Yazma komutları retriable idempotency header taşır; SQL transaction grup erişimini ve lock'ı kontrol eder. |
| Okuma | Group summary, leaderboard ve feed; kişisel stats ve goal progress; günlük dilim ve policy [hesaplama belgesinde](04-computables-and-privacy.md). |
| Güvenlik, hesap, entegrasyon | Block/report, export başlat/durum/indirme, reauth ve account deletion start. MVP harici veri yolu kapalı. Push cihaz token register/unregister, queue ölçümleri payload'sız. Sağlayıcı webhook V1x. |

### CI sözleşme matrisi

| Kimlik | Senaryo | Beklenen kanıt |
|---|---|---|
| API-01 | OpenAPI parse, tüm yerel `$ref` ve operationId, örnek payload'lar şemaya uyar. | OpenAPI 3.1 validator ve JSON Schema 2020-12 doğrulayıcı. Örnek hatalar da doğrulanır. |
| API-02 | 99 geçerli işlem + 1 uygunsuz içeren iki batch; timeout'tan sonra aynı body. | 99 tek entry, 1 terminal `rejected`, receipt ve rollup eşliği; hata ayrıntısında kaynak payload yok. |
| API-03 | İki edit, delete yarışı, create retry ile same-ID farklı body. | Yukarıdaki tabloya uygun 200 item results + doğru revision. |
| API-04 | Aynı kullanıcı iki DB bağlantısından transaction'lar ters sırada commit denemesi. | Pull cursor hareketi atlamaz, sıralı seq; farklı hesabın hareketi yok. |
| API-05 | 410 sonrası snapshot 2+ sayfa boyunca server delete ve local edit. | Snapshot + tail delete sonucu, live local taslak korunur; yanlış kullanıcı snapshot 404. |
| API-06 | A group üyesi, B owner/grup dışı, C engellenmiş, D ayrılmış, E hesap silme bekliyor. | Her surface ve ham tablo erişiminde pozitif/negatif ACL; yetki düşüşü ve stale epoch da kapsanır. |
| API-07 | OTP/Apple/Google, 401 refresh, yanlış issuer, expired signed URL, VPN/cihaz hesap geçişi. | Oturum ve pending outbox izolasyonu, request_id ve doğru error code. |
| API-08 | Staging smoke ile contract her endpoint, status, header, response şeması. | Hatalar dahil consumer/provider uyumu. API-01 yerel şema doğrulamasının yerini tutmaz. |

[`openapi.json`](openapi.json) üzerinde `API-01` `$ref` / `operationId` doğrulaması [`contract_oracle_test.dart`](../../app/test/contract_oracle_test.dart) ile, istemci tarafında `SupabaseSyncGateway` + `TrackingSyncCoordinator` + `SupabaseAccountGateway` adaptörleri (`app/lib/data/remote/`, `app/lib/features/sync/`) M2–M11 kapsamında eklendi. Kalan **Edge `/v1` HTTP adaptörü** (`GAP-A09`), **çift yönlü Drift SQLite snapshot/upsert yazımı** (`GAP-A01`), **otomatik sync + outbox çakışma çözümü** (`GAP-A06`), **eksik grup/profil/rıza `tally_api.*` RPC’leri** (`GAP-A02`) ve **canlı staging `API-08` smoke** (`GAP-C01`) maddeleri [canlı eksik listesinde](../release/missing-items-checklist.md) açıktır.

Uygulama PR'ında örnek komutlar: `redocly lint project-production/implementation/openapi.json`, ardından JSON Schema 2020-12 validator ile `components.schemas`, request/response örnekleri ve hatalı fixture'lar. CI araç sürümünü sabitle. URL mock testleri gerçek RLS/SQL testlerinin yanında çalışır. OpenAPI 3.1, örnekler ve Schema Object hakkında [OpenAPI 3.1 belgesi](https://spec.openapis.org/oas/v3.1.html).

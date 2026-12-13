# Prototip denetimi ve karar kuyruğu

**2026-12-13 · Güncel teknik kesit.** Kapsam uygulama (`app/` + `supabase/`), tüm planlama bölümleri ve resmi politika/işletim araştırması. [Kök README](../README.md), [Tasarım Sistemi v3.0](../DESIGN.md), [canlı eksik listesi](release/missing-items-checklist.md), [özgün plan](../project-planning/README.md), [matris](requirement-traceability.md) ve [merkezi eksikler](production-readiness.md). Planlama ağacındaki tarihsel metin korunur; sürüm değiştirmeden önce ilgili karar sahibini ve test kanıtını kaydet.

## Kaynak envanteri

| Kaynak | İnceleme ve üretime etkisi |
|---|---|
| `app/lib/` (82 Dart dosyası) | Dark-first v3.0 tasarım sistemi (`tally_tokens.dart`, `tally_components.dart`), Drift v4 şifreli hesap depoları, senkronizasyon, IANA dönemleri, grup açılışı ve yerel hatırlatıcılar uygulandı. |
| `supabase/` (25 migration) | İki kurulumda 378 pgTAP kontrolü ve PostgREST geçti. Deno 11/11 geçti. Canlı servis bağlantıları GAP-A03 ve GAP-A09 kapsamında açık. |
| `app/test/` (31 dosya), `app/integration_test/` | `130/130` Flutter testi geçti (5 ana ekran golden + 5 cihaz golden matrisi + UI uyumluluk testleri dahil). iOS simülatörü ve Android emülatöründe ikişer entegrasyon testi geçti. Fiziksel cihaz denetimi GAP-C03 kapsamında açık. |
| `app/android/`, `app/ios/` | İmzasız Xcode arşivi ve Android prod AAB derlendi. Widget ve kilit ekranı için KD-16 geçerli. Davet alan adı, imza ve fiziksel cihaz kanıtı bekliyor. |
| `01-product/` | Vizyon, kullanıcı senaryoları, FR/NFR, persona ve envanter korunur; çelişen MoSCoW veya kapsamlar altta karar olarak kaydedilir. |
| `02-research/` | Rakip ve hipotezler aynen kalır. Uyum ve entegrasyon politikalarının güncel kanıt katmanı [uyum klasöründe](compliance/). |
| `03-design/` | IA, 22 ekran ve F1–F8 giriş oluşturur. Üretim token/bileşen/route/state/erişilebilirlik tamamlaması [tasarım klasöründe](design/). |
| `04-architecture/` | Modüler monolit, yaklaşık veri modeli, Flutter/Drift ve Supabase, güvenlik, API, motorlar ve entegrasyonlar esas. Yetersiz alanlar [uygulama spesifikasyonunda](implementation/). |
| `05-development/` | MVP ve aday aşama kapıları korunur; mevcut backlog, test ve release taslağı uygulama sırasına açılır. |
| `06-business/` | Freemium, fiyat ve maliyet hipotezleri. Çekirdek grup özelliği kilitlenmez. Fiyat/hesap kararları sahibine aittir. |
| `07-management/` | D-001–018, A-01–12, R-01–15 ve Q-01–12 bağları geçerli. Döngüsel onay beklenmez, yayın ve harcama kapıları kayda alınır. |

## Koru, refactor et, değiştir

| Bileşen | Karar ve kanıt |
|---|---|
| Hassasiyet, kullanıcı ayırıcıları, BigInt toplamı ve hedefin hesaplanması | **Koru.** 1,5/1.5 okuma, yüzdelikler, değer kaybetmeden büyük toplam, test fixture. Üretimde metric precision ve hatalı tip kurallarıyla genişlet. |
| Sized UI listesi, tek tap hızlı kayıt, opsiyonel hedef, geçmiş ve edit/silme | **Refactor.** Davranışı ve TR etiket anlamını koru; feature view ve gerçek state/permission/empty failover’a taşı. Hız, odak, boş/0, silme onayı testlerine bağla. |
| Tracker/TrackingEntry/DailyGoal modeli | **Refactor/replace.** Sade public davranış ve fixture kalır. Tipli metrik/entry value/goal, immutable metric revision, stable mutation id, canonical precision, zaman zone modeli eklenir. |
| SharedPreferences donanım içi JSON snapshot | **Değiştir.** Drift transaction + outbox; legacy anahtar yalnız göç okuyucuda, karantina ve restart yolu ile. Büyük JSON, decode hatasında recovery, platform cache ve tüm-snapshot overwrite risklerini kapat. |
| Web Locks + static write queue | **Sınırlı koru.** Geçiş testlerinde davranış kıyası. Android/iOS üretim sözleşmesi DB transaction ve sunucu idempotency. Web belge/önizleme; storage-process lock tenant kontrolü veya offline native revocation yerine geçmez. |
| iOS/Android proje kabuğu ve cihaz smoke | **Koru ve tamamla.** Workspace, Runner scheme, Gradle, Flutter plugin ve native kabuk temel. Ortam/id/signing ve CI izolasyonu ekle. Dosya varlığı derleme/test kanıtı değildir. |
| Katı sızıntı önlemi | **Yeni.** Raw entry/value owner-only, paylaşım projection ve RLS/API testleri. İzin iptali offline iken matematiksel olarak anında ulaşamaz; kısa yetki penceresi ve yerel gizleme SLA ile ölçülür. |

## Çelişkiler, önerilen varsayılanlar ve sahipler

| Karar | Kanıt / çelişki | Üretim önerisi | Kim ve ne zaman |
|---|---|---|---|
| KD-01 | D-002/003/004/005/012 öneri, prototip yalnız Flutter. | Flutter + Supabase/PostgreSQL EU + Drift, Riverpod ve modüler monolit. PoC yerel, gerçek PII staging/prod ancak aktarım kararından sonra. | Ürün ve teknik sahip, PR-002/004. |
| KD-02 | Security/API'de paylaşılan ham entry’ye grup SELECT mümkün. Hassasiyet ve metric allowlist ile uyumsuz. | Owner-only ham entry ve values; grup okuması yetki kontrolünden geçmiş metrik projeksiyonu. Raw detay, not, seçilmeyen metrik ve token hiç dönmesin. Core share explicit default, otomatik açma ayrı consent. | Teknik ve güvenlik sahibi, PR-016/017. |
| KD-03 | System architecture son-yazan-kazan, DB taslağı sürüme göre upsert. İki gerçek cihaz düzenlemesi veri yok edebilir. | Base revision ve CAS; stale edit 409, iki sürüm diff ile kullanıcı seçimi, tombstone remove-wins. Idempotency operation ID ile bağımsız. | Teknik sahip, PR-009/010. |
| KD-04 | FR-G2 [K] MVP, roadmap “hedef türleri tam” V1 ve envanter aralık/tarihli V1. | Açık FR-G2 korunsun; comparator ve dönem kapsama dahildir. Farklı bir MVP fazlaması ancak yazılı owner kararı. FR-G5 otomatik dönem yenileme V1. | Ürün sahibi, PR-014 önce. |
| KD-05 | FR-T4 MVP kronometre/tekrarlı S, FR-D1 kronometre M, panelde checklist V1 veya Could MVP. | Kronometre M, tekrarlı Should, checklist V1. Kronometrenin arka plan ve kapanış davranışını pilot öncesi cihazda doğrula. | Ürün sahibi, PR-013/022/033. |
| KD-06 | FR-T3 [K] 10, MVP tablosu enerji tipini listede atlıyor. | 10 tipi koru; energy kişisel ve sensitive varsayılanlı. İlk pilotta hangi tiplerin arayüzden açıldığı ayrı onaylı flag olabilir. | Ürün/hukuk, PR-006/023. |
| KD-07 | FR-S5 ve US-902 MVP total/frequency/consistency; ekran envanteri yalnız toplam. | Üç kriter MVP, diğerleri V1. Kurallar ve hassas veriler için competition kapalı. | Ürün sahibi, PR-018. |
| KD-08 | D-014 keep üye adıyla, revocation/PII ve üyelik bağını uzatır. | Varsayılan remove; açık keep onayı varsa ayrılan kimliği yeniden açmadan, normalize projeksiyonda geçmiş toplam katkısı ve sıralama dışı. Politika ve UX onayı yoksa keep açılmaz. | Ürün/hukuk, PR-015/017/023. |
| KD-09 | NFR-7 sıfır veri kaybı, Pro günlük yedek. | Taahhüt alanlarını ayır; sıradan retry/commit için 0; disaster sunucu için ölçülen RPO ve hedef; fiziksel cihaz kaybolmuş ve hiç sync olmamış kayıt geri getirilemez. | Ürün + ops sahibi, PR-021. |
| KD-10 | UC-8 izinle paylaşımı bekliyor; kaynak/mağaza izni kullanıcı rızasıyla tek başına doğmaz. | MVP connector yok, V1.x kişisel health; kaynak+amaç+platform+kullanıcı izni ayrı deny-by-default. Strava sosyal yok. | Hukuk + release sahibi, PR-032/036/037. |
| KD-11 | Öğrenci kaması ve 18 altı ihtimali var, çocuk/health/transfer hakları belirlenmedi. | Şimdilik 18+ pilot önerisi; FR/MVP kapsamı değiştirilmez. Ülke/yaş ve özel nitelik için hukuk kararı olmadan ilgili kullanım açılmaz. | Kullanıcı ve hukuk, PR-023/028. |
| KD-12 | Otomatik sayaç davranışı arka plan kısıtına bağlanmış; App kill ve DST tanımsız. | Background tick zorunlu değil; UTC başlangıç/bitiriş, monotonic fark varsa doğrulama, persist edilmiş oturum ve IANA parçalama. | Teknik sahip, PR-013. |
| KD-13 | Root README bir dokümanda hâlâ “Kod yazılmadı” diyebiliyor, ayrı root canlı prototipi tanıyor. | Durumun kaynağı canlı repo ve bu audit. Orijinal planlama ağacının tarihsel metnini olduğu gibi koru. | Bu denetimle bilgi notu. |
| KD-14 | MVP’de tam admin panel V1, fakat abuse/UGC güvenli yürütülmeli. | MVP yalnız dar, denetimli rapor triage ve acil askı kanalı. Genel yönetim paneli V1. | Ops/ürün, PR-027/034. |
| KD-15 | Basit sayısal girişte pozitif değer zorunlu, boolean false ve ölçümlü sıfır semantiği farklı. | Haritalanmış gerçek 0 ile `no_data` ayrılır; değer aralığı, pozitif baskısı ve rounding tip katalogu üzerinden. | Teknik sahibi, PR-006/014. |
| KD-16 | GAP-B06 için V1 kapsam kararı. | WidgetKit, Glance, Live Activity ve kalıcı Android bildirimi V1’e alındı. Kısayollar uygulamada takip seçimi sonrasında Drift üzerinden çalışır. | Ürün sahibi, 2026-12-12. Fiziksel doğrulama PR-013/022 kapsamında açık. |
| KD-17 | İlk tasarım sistemindeki yeşil Light/Dark palet, metin etiketli tab bar ve 200% kontrolsüz yazı ölçeği yerine sosyal akış odaklı v3.0 UI talebi. | Dark-first Lime v3.0 (`#0E0F13`/`#C8F53C`, 11 ortak bileşen) aktif; Light mod semantik tokenlarla ileriki sürüme ertelendi. `GlassTabBar` sıfır-`BackdropFilter` + `RepaintBoundary` iOS 26 düzeninde (`4` eşit sekme `52×36` beyaz %10 kapsül + ayrık `60×60` lime `+` FAB, platforma duyarlı alt boşluk `16/12/22/56`); sistem yazı ölçeği `1.0–1.3` arası kırpılır; düşük RAM/high-contrast `#1B1D25` opak yüzey, Android 15 edge-to-edge ve 5-cihaz golden matrisi uygulanır. | Ürün sahibi yönlendirmesiyle 2026-12-13'te uygulandı (`DESIGN.md`); fiziksel cihaz doğrulaması GAP-C03 kapsamında açık. |

## Risk önceliği

1. **P0 veri sızıntısı** · R-03/R-05/R-09. Bütün erişim yolları: DB RLS, definer RPC, Realtime, export, Storage, feed, log ve cache. Doğrulama, roller ve iki tenant ile iki yönlü test.
2. **P0 veri kaybı** · R-07/R-13. Legacy göç, iki cihaz edit/delete, ACK kaybı, idempotency ve restore ledger. Doğrulama, 100 offline kayıt, fault injection ve denetlenmiş kurtarma.
3. **P0 yayın ve politika** · R-04/R-05/R-06. Hukuk ve gerçek imza/mağaza gate’leri; kaynak bazlı özellik açılışı. Kullanıcının onay/bütçe/hesap süreci ayrı.
4. **P1 performans/UX** · R-01/R-10/R-15. Yerel p95, DST ve erişilebilirlik; ölçüm olmadan karmaşık altyapı kurulmaz.
5. **P1 iş/ops** · R-02/R-08/R-11/R-12/R-14. 3 pilot, 4. hafta retention, veri minimizasyonu, bütçe takipleri ve nöbet sahibi.

Sonraki ellere teslimde aktif iş sırası [canlı eksik listesi (A / B / C)](release/missing-items-checklist.md) üzerinden izlenir: önce Bölüm A (çift yönlü Drift sync, eksik RPC’ler, Edge `/v1`, UI/UX eksikleri) ve Bölüm B (`GAP-B01` Docker/pgTAP doğrulaması, iOS/Android native üretim ayarları), ardından Bölüm C (bulut kurulumu, 4 fiziksel cihaz ve hukuk/mağaza geçitleri). Prototip uygulama kimliği `dev.tallyapp.tally` üretim için kullanım hakkı veya App Store Connect kaydı kanıtı taşımaz.

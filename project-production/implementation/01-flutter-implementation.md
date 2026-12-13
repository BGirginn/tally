# Flutter uygulama tasarımı

Durum: **M1–M11 üretim çekirdeği uygulandı (2026-12-12); kalan istemci/UI eksikleri [canlı eksik listesinde](../release/missing-items-checklist.md) (`GAP-A01..A14`).** Referanslar [mevcut uygulama](../../app/README.md), [sistem mimarisi](../../project-planning/04-architecture/system-architecture.md), [MVP kapsamı](../../project-planning/05-development/mvp-scope.md) ve [gereksinimler](../../project-planning/01-product/product-requirements.md).

> **2026-12-12 Güncel Durum Özeti:** Drift v3 + şifreli çoklu hesap depoları (`account_tracking_database.dart`), `core/failures.dart`, saf Dart `features/*/domain/*.dart` motorları (`Production M5/M6` sınır testiyle doğrulanmış), `HybridGroupRepository`, `TrackingSyncCoordinator`, `OnboardingScreen`, `NotificationsScreen` ve `UnitSystemController` eklendi (`94/94` Flutter testi yeşil). Kalan işler çift yönlü Drift snapshot/upsert yazımı (`GAP-A01`), kalıcı `SharedPreferences` enjeksiyonu (`GAP-A05`), otomatik sync + uzak config kapısı (`GAP-A06`), gerçek dosya/PNG dışa aktarma (`GAP-A08`), `TallySemanticColors` `ThemeExtension` (`GAP-A10`), `#02/#09/#10/#19` ekranları (`GAP-A12`) ve `timezone` / OS bildirim (`GAP-A14`) olarak açıktır.

## Mevcut giriş noktaları

| Dosya | Gözlenen davranış | Üretime geçiş |
|---|---|---|
| [main.dart](../../app/lib/main.dart) | Riverpod açılışta mobil platformlarda Drift, web önizlemesinde `TrackingStore` oluşturur ve yerel okuma hatası için yeniden deneme sunar. Bugün ve takip detayı [takip controller'ı](../../app/lib/features/tracking/tracking_controller.dart) üzerinden çalışır. TR/EN metinler ARB'den gelir. Gece yarısı ve resume'da yerel gün tazelenir. | Yapılandırılmış mobil derleme Supabase oturumu ve hesap deposunu açıyor. Legacy kurtarma ayrıntıları bekliyor. Komut hatalarını ortak tipli sözleşmeye geçir. |
| [tracking.dart](../../app/lib/tracking.dart) | `TrackingStore` mevcut JSON snapshot'ını kullanan repository adaptörü. [Model ve miktar yardımcıları](../../app/lib/features/tracking/domain/tracking_models.dart) saf Dart'ta. Sayı bireysel girişte tam sayı yüzde birlik, toplamda BigInt. Düzenleme giriş tarihini korur. | İçe aktarma adaptörüne ve karakterizasyon testlerine temel olur. Ekran akışı Drift stream, komutlar use case üzerinden çalışır. |
| [goal.dart](../../app/lib/goal.dart) | Kullanıcının seçimine bağlı günlük minimum ve sınırlandırılmış yüzde. | Eski hedefleri aynı semantik ile koru. Yeni hedef motorunu kayıt yazma yolundan bağımsız bağla. |
| [tracking_lock_web.dart](../../app/lib/tracking_lock_web.dart) | Varsa tarayıcı `navigator.locks` ile snapshot yazımını kilitler. | Web önizlemesini üretim çevrimdışı/yükseltme kanıtına dahil etme. Yükseltme kapsamını iOS ve Android için imzalı eski paketle doğrula. |

## Modüller ve bağımlılıklar

| Modül | Sahip olduğu sözleşmeler |
|---|---|
| `app/` | Bootstrap, Riverpod provider scope, go_router, tema, localization, ortam seçimi. Auth, link ve veri deposu yaşam döngüsünün tek sahibi. |
| `core/` | `Clock`, `Calendar`, UUID, canonical decimal, bağlantı sinyali, yerelleştirilebilir hata kodu. Domain saf Dart. |
| `features/tracking/` | `Tracker`, `Metric`, `Entry`, tip kataloğu, `SaveEntry`/`DeleteEntry`, editör ve widget'lar. |
| `features/timer/` | Cihaz başına tek taslak, `TimerClock`, pause/resume/recovery, kayda dönüştürme. |
| `features/goals/`, `features/stats/` | Bağımsız hedef tanımı, takvim penceresi, saf hesaplar, kişisel Drift okuma modelleri. |
| `features/account/`, `features/groups/` | Auth state, profil, link/davet, üyelik, katılım, paylaşım seçimi, grup istatistiği/akışı, engelle/şikâyet. |
| `data/local/`, `data/sync/`, `data/remote/` | Drift şeması ve migration, hesap başına outbox, wire DTO ve transport, cursor, retry/scope invalidation. DTO domain modeline dönüşmeden widget'a ulaşmaz. |

Widget → controller/use case → repository arayüzü → Drift/API adaptörü; Domain Flutter, Drift ve ağ bağımlılığından ayrılır. Provider'lar repository ve saati enjekte eder. `AsyncValue` okuma durumunu, bağımsız komut sonucuyla birlikte taşır. Kaydetme animasyonu yerel transaction bitince kapanır ve stream kartı günceller. Sunucu kabulüne kadar senkron bekleme işareti tutulur. Widget'ın aynı kimlikli iki tıklaması ikinci bir komut çıkarmamalı. Üyelik, davet, rol ve hesap işlemleri çevrimiçi gerekir. Kişisel kayıt/hızlı sayaç/düzenleme/silme çevrimdışı çalışır. Offline paylaşım isteği varsa kayıt kişisel kaydedilir ve hedef ayrı mutasyon olarak bekler. Sunucu reddederse kişisel kayıt görünür kalır.

## Açılış ve oturum

Mobil Supabase SDK, yapılandırılmış ortamda session ve PKCE doğrulayıcısını Keychain/Keystore'a yazar. Apple ve Google dönüşü yalnız aynı ortamın `dev.tallyapp.tally://auth/<ortam>/callback` adresindeki tek PKCE koduyla kabul edilir. E-posta kodu mevcut hesabı doğrular. Hesap değişiminde görünüm hemen kapanır. Eski Drift bağlantısı kapanmadan yeni hesap açılmaz ve geç tamamlanan oturum eski veriyi yeniden gösteremez. Geliştirme dışında HTTPS gerekir. [SDK uygulaması](../../app/lib/data/remote/supabase_account_auth.dart) · [Yaşam döngüsü](../../app/lib/features/account/tracking_session_scope.dart) · [Sentetik SDK testi](../../app/test/supabase_account_auth_test.dart)

1. Uygulama flavor'ı ve yerel şema açılır. Eski depoya yazım kapatılır, [import](02-data-migrations.md) ve daha sonra secure session kurtarma çalışır. İlk render açılış, boş durum, hazır, kurtarma veya kilitli oturumdan birini gösterir.
2. `localOnly` üretimde yalnız yükseltmeyle gelen eski kişisel veriyi kurtarma ve isteğe bağlı aktarma alanıdır. Yeni kurulumda orijinal F1 uyarınca anonim hesap açılmaz. Giriş yapınca uzaktaki `sub` güvenli şekilde doğrulanır, account DB açılır. Yerel veriyi ekleme onayı `sub` ile ilişkilidir. UI bu aşamada ayrı kişisel alanları gösterir.
3. Auth yönlendirmeleri Apple/Google ve e-posta OTP için SDK'dan geçer. OAuth callback allowlist ve ortama özel callback; OTP loglanmaz. Bir auth linki davet bağlantısı olarak işlenmez. Bekleyen davet token’ı kısa süre bellek/güvenli depoda tutulur, oturum açılınca kullanıcıya grup katılımı gösterilir.
4. `offlineAuthenticated` yalnızca cihazda daha önce bağlanmış ve halen açık hesaba kişisel okuma/yazma verir. Ağ gelince tek refresh işlemi ve senkron. Güvenli oturum reddedilirse `reauthRequired`, kişisel taslaklar kilitli alanda kalır. Ekranlar, arkadaş/grup verisi ve link açıcı auth doğrulaması bitene kadar hesaplar arasında taşınmaz.
5. Oturum kapama/hesap değişimi ağ işlerini ve eski stream’leri yaşam döngüsü etiketiyle iptal eder. Await sonrası hesap kimliği yeniden kontrol edilir. Gönderilmemiş veriler için durum, yeniden girişle devam ve açık silme seçenekleri gösterilir. Onaylanan hesap silmede tokenlar, DB/backup anahtarı, outbox ve medya temizlenir. [Supabase Flutter belgeleri](https://supabase.com/docs/guides/getting-started/quickstarts/flutter), [PKCE akışı](https://supabase.com/docs/guides/auth/sessions/pkce-flow).

## Kayıt doğrulama

Kimlik, aynı kayda yapılacak düzenleme için sabit UUID'dir. Kullanıcı girdisi decimal parser ile doğrulanır. TR virgül ve nokta kabulü korunur. Kanonik ondalık değeri JSON metni, UI’da locale formatlıdır. Kataloğun tip, alan zorunluluğu, min/max, seçenek ve birim doğrulaması hem istemci hem sunucuda uygulanır. Boyut değiştiren bir düzenleme yeni metrik kimliği açar ve eski girişleri önceki tanımla okur; yalnız gösterim etiketi değişebilir. Arşivlenmiş tracker'ın geçmiş kayıtları okunabilir, yeni kayda izin verilmeyen durumda bekleyen mutasyon yerel taslak olarak kalır. Karşılaştırmalar ve toplam BigInt/decimal ile yapılır. `double` yalnızca görsel yüzde içindir. Tip ve sınır tablosu [hesaplama tasarımında](04-computables-and-privacy.md).

## Kronometre ve takvim

- Taslak durumları `running → paused → running → finished` ve `cancelled`. Bir cihaz/hesap için tek açık taslak. Start/pause/resume/split/finish Drift transaction. `finish` işlemi taslağı kapatır, entry ve outbox oluşturur. Çift finish aynı tamamlanan kayıt kimliğini döndürür. Silinen kayda bağlı timer otomatik yeniden açılmaz.
- Her segment için UTC başlangıç/bitiş ve süreç içi monotonik ölçülen tam milisaniye sakla. Ticker yalnızca ekrandaki tahmini yeniler. Pause süresi dahil edilmez. Açılışta kalıcı taslağı yükle. Monotonik referans öldürülmüş süreçte taşınamıyorsa UTC farkını **tahmin** olarak göster ve kullanıcı doğrulaması al. Geri giden saat, belirgin UTC/monotonik ayrışması veya yeniden başlama sonucu şüpheli aralıkta süre düzeltme veya taslağı atma seçeneği sun. Bu tür düzeltilmiş süreyi T1 manuel kaydet. Flutter yaşam döngüsü bildirimleri atlanabildiği için kalıcı durum lifecycle callback'e bağlanmaz. [Flutter AppLifecycleState](https://api.flutter.dev/flutter/dart-ui/AppLifecycleState.html).
- Kaydedilen kişisel takvim dilimi IANA adı, UTC anı ve ilk yazımda türetilen yerel gün ile taşınır. Sonradan seyahat eski günü değiştirmez. Bir zaman editörü DST boşluğunda olmayan saati reddeder, iki kez yaşanan saatte UTC ofset seçimi ister. Tek günlük manuel girişin tarihi bir kez atanır. Zamanlayıcı süreleri kişisel ve grup dilimlerinde kendi gece yarılarından bölünür. DST günleri 23/25 saattir; `nextLocalMidnight - currentLocalMidnight` UTC anları kullanılır, 24 saat eklenmez. [Dilimleme kuralı ve örnekler](04-computables-and-privacy.md).
- Saat dilimi güncellendiğinde Bugün ekranının bir sonraki yenileme anını yeniden hesapla. Resume, saat değişimi sinyali ve zamanlayıcı fallback'i birlikte kullan. Sunucu sert uç olarak `received_at + 24 saat` sonrası girişleri reddeder. Sunucu UTC kabul zamanını kendisi belirler.
- Arka plan kronometresi için zamanlayıcı çalışıyor varsayımı yok. Bildirim ve widget süre gösterimi ürün kapsamı ayrı açıldığında platform bazında ölçülür.

## Dilimler ve doğrulama sırası

| Uygulama dilimi | Doğrulama |
|---|---|
| 1 · Mevcut UI + Drift | Karakterizasyon testlerinin yerel depo versiyonu; eski fixture ile dakika sınırında toplam, hedef kaldırma ve tarih koruma. Gerçek cihaz eski paket → yeni paket. |
| 2 · Tipli giriş + zamanlayıcı | Bilinen 10 tip ve boş/0/yanlış tip; TR/EN ve büyük yazı; süreç ölümü, gece yarısı, DST, seyahat. |
| 3 · Oturum + sync | 100 offline kayıt, geri çevrilen düzenleme, hesap değişiminde in-flight yanıt, disk dolu, yeniden açma, bağlantı gelip gidince duplicate yok. |
| 4 · Grup + hedef/istatistik | Davet → katılım → kişisel kayıt → paylaşım → grup toplamı → geri alma. Üyelik/engellenme churn ve offline kullanıcıya uygun stale durumu. |
| 5 · Dağıtım kanıtı | `flutter analyze`, `flutter test`, test ortamında iki iOS + iki Android; yerel kaydetme p95 <300 ms ürün kapısı; ölçüm raporunda cihaz, veri boyutu ve build. |

Yayın sıralaması için [DB ve yükseltme planı](02-data-migrations.md), senkron hata ve retry davranışları için [API tasarımı](03-sync-api.md).

# Tally ajan çalışma rehberi

Bu dosya repo kökünden tüm alt yollara uygulanır. Kullanıcının güncel talebi ve daha dar kapsamlı repo talimatı önceliklidir. Bu dosya repo kökünden tüm alt yollara uygulanır. Kullanıcının güncel talebi ve daha dar kapsamlı repo talimatı önceliklidir. Proje yerel ve bulut-hazır **M1–M11** üretim çekirdeğine sahiptir; ancak canlı yayın geçitleri ([yayın geçitleri](project-production/release/release-gates.md) ve [canlı eksik listesi](project-production/release/missing-items-checklist.md)) kapanmadan son kullanıcıya dağıtım yetkisi oluşmaz.

## Kaynak ve iş sırası

1. [Kök README](README.md), [vizyon](project-planning/01-product/product-vision.md), [FR/NFR](project-planning/01-product/product-requirements.md), [MVP kapsamı](project-planning/05-development/mvp-scope.md), [mevcut kararlar](project-planning/07-management/decision-log.md).
2. [Canlı eksik listesi](project-production/release/missing-items-checklist.md), [üretim hazırlığı](project-production/production-readiness.md), [izlenebilirlik](project-production/requirement-traceability.md), [kararlar](project-production/audit-and-decisions.md) ve [backlog](project-production/release/delivery-backlog.md). İstenen GAP-xxx / PR-xxx ve varsa legacy E/US görevine bağlan. Kapsam çelişirse [K] gereksinimi koru, karar gereken değişikliği sahibine çıkar.
3. Çalışılan modülün [implementation](project-production/implementation/), [design](project-production/design/), [infrastructure](project-production/infrastructure/), [operations](project-production/operations/), [compliance](project-production/compliance/) ve [release](project-production/release/) belgelerini oku.
4. Test veya yayımlama kanıtı, kod, prototip ve planı ayrı tut. [Geçitler](project-production/release/release-gates.md) kapanmadıkça prod durumu değişmez.

`app/` Flutter (Drift v3 + Riverpod + Supabase adaptörleri; `app/lib/`, mobil sarmalayıcılar `app/ios/` ve `app/android/`, testler `app/test/`, `app/integration_test/`). `supabase/` PostgreSQL şema migrasyonları, RLS kuralları ve pgTAP testleri. `project-planning/` tarihsel asıl plan ve ürün girdisi. Güncel uygulama tasarımı ve tamamlayıcı kararlar `project-production/`. Framework cache ve `local.properties`, imzalama dosyaları, SDK paths ve üretilmiş derleme dışarı taşınmaz. Git metadata yoksa otomatik GitHub oluşturma veya remote ekleme gerekmez.

## Mimari ve geliştirme kuralları

- Onaylı Flutter davranışlarını normal girişten koru. Önerilen üretim hedefi modüler monolit, Supabase/PostgreSQL + RLS ve Flutter/Drift + Riverpod. Mikroservis, ayrı kuyruk platformu ve ikinci veri deposu ancak ölçülen, kayda alınmış ihtiyaçla.
- Feature domain saf Dart ve typed failure. Repo/adapters sınırı dış IO, DI composition root. UI, cache/DB/RPC ham kayıtlarına ya da key’lere doğrudan bağlanmaz. Domain saat, network ve key store’ı girişten alır. Bağımlılık eklemeden önce mevcut çözümü ve maliyeti değerlendir.
- Kayıt ve outbox aynı Drift transaction. Stable mutation ID, beklenen taban revision, bounded retry ve tombstone. Güncel olmayan edit silineni diriltmez. Sunucu kullanıcı ve scope’ı JWT/üyelikten türetir. Client supplied owner/trust/security bayraklarına güvenme.
- Kanonik metrik değerleri, versiyonlu tanım, IANA zaman dilimi ve açık precision. Boş veri sıfır değildir. Gece yarısı ve DST’yi sabit 24 saat kabul etme. Timer, arka planda Flutter ticker çalışmasına dayanmaz.
- Ham kayıt sahibiyle sınırlı kalır. Grup, izinli metrik projection görür. Bir kayıt tek giriş, bağlı paylaşımlar ayrı. Hassas, sağlayıcı kısıtlı, beklemede veya doğrulanmamış veriler deny-by-default. Source edit ile manuel statüsüne geçmez. Bu kurallar export, feed, notification, analytics, storage ve cache için de geçerli.
- Migration expand → backfill → contract. N/N-1/N-2, tombstone ve deletion ledger dahil. İmza anahtarı, OAuth secret, servis anahtarı, gerçek kullanıcı değeri ve ham request/response artefakta girmez. Test verisi sentetik; prod restore tatbikat ortamında yalnız özel erişimle.
- Güncel üçüncü taraf şartını resmi URL ve erişim günüyle doğrula. Teknik erişim, kişisel/ticari veri kullanma izni değildir. Kullanıcı seçimi, hukuki dayanak ve sağlayıcı izni ayrı kontroller. Yaş, ülke, marka, bütçe, faturalama ve ürün kapsamı onayı uydurma.
- TR/EN, light/dark, dinamik yazı ve erişilebilirlik. 22 ekran için [tasarım sistemi](project-production/design/design-system.md), [ekran sözleşmesi](project-production/design/screen-specifications.md). Rekabet, dış entegrasyonlar, analitik ve ops flag varsayılanları dokümanlarındaki yetki koşullarına uyar.
- Aktif geliştirme turlarında talebin verdiği kapsam içinde küçük, testli teslimler yap; uygulama/test hatasını kaynakta düzelt ve gereksiz refactor, platform kurulumları veya eser ekleme. Bu belge tek başına mağaza yayını veya hukuk/harcama onayı vermez.

## Doğrulama

```sh
cd app
flutter pub get
dart format --output=none --set-exit-if-changed lib test integration_test
flutter analyze
flutter test
flutter devices
flutter test integration_test/mobile_tracking_test.dart -d <device-id>
```

Flutter, Xcode ve Android Studio yolu [app README](app/README.md). Yazılan platform veya araç yoksa sonuç “çalıştırılmadı” olarak kalır; kullanıcı izin vermeden IDE/runtime kurma, hesap açma veya şirket ayarı değiştirme. Backend ve release doğrulaması [altyapı](project-production/infrastructure/environments-delivery.md) ve [geçitler](project-production/release/release-gates.md). Test durumu başlatıldı/başarılı/başarısız/çalıştırılmadı ayrımıyla yazılır. Hassasiyet, idempotency, legacy göç, seçim iptali, yetki negatif test, two-device ve gerçek cihaz metrikleri özellik kapsamına göre eklenir.

## Onay ve teslim

- Harici repo/push, mağaza yayını, dış mesaj, servis sözleşmesi, ücretli kaynak, credential/sertifika değişikliği ve gerçek veri aktarımı için konuşmadaki kullanıcı yetkisini kontrol et. Otomatik onay ile ürün/mağaza/hukuk kararı oluşmaz.
- Küçük pratik tercihleri geri döndürülebilir varsayım olarak yaz. Veri kaybı, silme saklama, kaynak kapsamı veya özellik fazlaması kararı değişecekse decision id ve sahibi ekle.
- İş sonunda değişen dosyalar, komut ve gerçek sonuçlar, bekleyen platform/kanıt ve kararları raporla. Herhangi bir eksiği doğrulayıp kapattığında [canlı eksik listesinde](project-production/release/missing-items-checklist.md) `[x] Tamamlandı` (tarih ve test kanıtıyla) olarak işaretle; [merkezi kayıtta](project-production/production-readiness.md) ilgili paketin durumunu ve [izlenebilirlik matrisini](project-production/requirement-traceability.md) güncel tut. Bir test kırmızıysa veya çalıştırılmadıysa ürünü hazır ilan etme.

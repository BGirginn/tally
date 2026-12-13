# Tally — Canlı Eksik Listesi ve Dağıtım Kontrolü (A / B / C)

> **Tarih:** 2026-12-13 · **Yayın Durumu:** **KAPALI** (A, B ve C bloklarındaki kritik engeller kapanmadan son kullanıcıya dağıtım yapılmaz)
> **Kapsam:** Son kullanıcıya (App Store / Google Play) çıkabilmek için gereken **kod içi (A)**, **native + yerel Docker/Supabase doğrulaması (B)** ve **bulut/cihaz/operasyon/hukuk/mağaza (C)** eksiklerinin tamamının tek canlı kaydıdır.

---

## AI Ajan ve Geliştirici Devir Protokolü (Zorunlu)

Yeni bir AI ajanı veya geliştirici bu projede çalışmaya başladığında şu sırayı izler:

1. Önce bu belgedeki `[ ]` açık maddelerden birini seç ve ilgili [üretim hazırlık kaydı](../production-readiness.md) (`PR-xxx`) ile [uygulama planı/özgün gereksinim matrisini](../requirement-traceability.md) oku.
2. Herhangi bir maddeyi kodlayıp/çalıştırıp yeşil gördüğünde **aynı oturum içinde**:
   - Bu belgedeki satırı `[x] **Tamamlandı** (YYYY-AA-GG · <kısa komut/test kanıtı>)` biçimine çevir.
   - İlgili `PR-xxx` satırını [production-readiness.md](../production-readiness.md) içinde güncel durum ve kanıt linkiyle güncelle.
   - Etkilenen gereksinim satırlarını [requirement-traceability.md](../requirement-traceability.md) içinde güncelle.
3. **Doğrulama kanıtı olmadan `[x] Tamamlandı` yazmak yasaktır.** Başlatılamayan veya dış hesap/donanım gerektiren işler `[ ]` kalır ve nedeni açıkça belirtilir.
4. İş sonunda `dart format --output=none --set-exit-if-changed lib test integration_test`, `flutter analyze` ve `flutter test` (`app/` altında) ile veritabanı değiştiyse `bash supabase/verify-database.sh` (repo kökünde) çalıştırılır; kırmızı test varken ürün hazır ilan edilmez.

---

## Tamamlanan Taban Özeti (2026-12-13 · M1–M11 + UI v3.0)

Bu taban **tamamlanmış ve test edilmiş** durumdadır; aşağıdaki listede sıfırdan tekrar yazılmayacak, yalnızca üzerlerindeki eksikler kapatılacaktır:

| Katman | Mevcut Durum | Doğrulanan Kanıt / Konum |
|---|---|---|
| **Flutter Çekirdek & Mimari** | `82` uygulama Dart dosyası ([`app/lib/`](../../app/lib)), saf Dart domain sınırı (`features/*/domain/*.dart`), typed `AppFailure` ([`failures.dart`](../../app/lib/core/failures.dart)), Riverpod provider kapsamı, `.github/workflows/flutter-ci.yml`. | `flutter analyze` temiz, `dart format` temiz (`115` dosya, `0` değişen), **`130/130` Flutter testi yeşil** (`31` dosya, [`app/test/`](../../app/test)). |
| **Yerel Veritabanı (Drift v4)** | Normalize Drift v4 SQLite + `sqlcipher_flutter_libs` (`ChaCha20` çoklu hesap izolasyonu), Platform Keychain/Keystore, atomic outbox tablosu, legacy `SharedPreferences` içe aktarma ve hesap claim altyapısı (`legacy_claim.dart`). | [`tracking_database.dart`](../../app/lib/data/local/tracking_database.dart), [`account_tracking_database.dart`](../../app/lib/data/local/account_tracking_database.dart), [`drift_tracking_repository_test.dart`](../../app/test/drift_tracking_repository_test.dart). |
| **Takip, Kronometre, Hedef & İçgörü** | 10 tipli metrik kataloğu (`contract_oracle_test.dart`), 8 sürümlü şablon, IANA/DST gece yarısı bölme (`splitTimerSegmentByDay`), kill/restart UTC kurtarma, günlük/haftalık/aylık hedefler + 2 gün/ay dinlenme jokeri, seri, 28 günlük heatmap + `7g/30g/90g` trend grafiği + erişilebilir veri tablosu + ay takvimi, doğrusal tahmin ve türetilmiş özet önizleme. | [`metric_catalog.dart`](../../app/lib/features/tracking/domain/metric_catalog.dart), [`timer_engine.dart`](../../app/lib/features/tracking/domain/timer_engine.dart), [`goal_engine.dart`](../../app/lib/features/tracking/domain/goal_engine.dart), [`insights_card.dart`](../../app/lib/features/tracking/insights_card.dart). |
| **Grup, Sosyal, Bildirim & Taşınabilirlik** | Kapalı grup modelleri, 3 hazır şablon, şablon paylaşımı, `HybridGroupRepository` (çift-mod remote `createGroup`/`leaveGroup`/`sendNudge` + offline kuyruk), sabit emoji reaksiyon, teşvik, challenge, etkinlik/RSVP, Haftanın Enleri (`computeGroupHighlights`), engelle/şikâyet, `NotificationInbox` (#17), gerçek dosya JSON/CSV dışa aktarma + önizlemeli CSV içe aktarma, `#02/#09/#10/#19` ekranları + `RepaintBoundary` PNG kart yakalama. | [`hybrid_group_repository.dart`](../../app/lib/features/groups/hybrid_group_repository.dart), [`group_detail_screen.dart`](../../app/lib/features/groups/group_detail_screen.dart), [`privacy_data_screen.dart`](../../app/lib/features/account/privacy_data_screen.dart), [`milestone_m12_m15_test.dart`](../../app/test/milestone_m12_m15_test.dart). |
| **UI v3.0, Dil & OpenAPI** | Dark-first v3.0 Lime tasarım sistemi ([`DESIGN.md`](../../DESIGN.md), [`tally_tokens.dart`](../../app/lib/core/design/tally_tokens.dart), [`tally_components.dart`](../../app/lib/core/components/tally_components.dart)), 11 ortak bileşen, sıfır-`BackdropFilter` iOS 26 düzeni (4 eşit `Expanded` sekme kapsülü `52×36` beyaz %10 aktif gösterge + ayrık `60×60` lime `+` FAB, `RepaintBoundary`, `home/group/bar_chart/28px avatar`, platforma duyarlı alt boşluk `16/12/22/56`, klavyede gizlenme), Android 15 edge-to-edge + düşük RAM/high-contrast `#1B1D25` opak yüzey, `1.0–1.3` metin ölçeği kırpma, Reduce Motion fade, `560dp` tablet sınırı, `TallyResponsiveGrid`, ilk açılışta kalıcı `OnboardingScreen` (#01), TR/EN `flutter gen-l10n` (Light mod `KD-17` ile ertelendi), `5`-cihaz golden matrisi ve `API-01` OpenAPI 3.1 `$ref` / `operationId` doğrulayıcı. | [`presentation_test.dart`](../../app/test/presentation_test.dart), [`ui_quality_audit_test.dart`](../../app/test/ui_quality_audit_test.dart), [`device_matrix_golden_test.dart`](../../app/test/device_matrix_golden_test.dart), [`screens_golden_test.dart`](../../app/test/screens_golden_test.dart), [`contract_oracle_test.dart`](../../app/test/contract_oracle_test.dart), [`openapi.json`](../implementation/openapi.json). |
| **Supabase SQL & pgTAP** | `25` SQL migration (`20261210102000`–`20261212110000`), `22` pgTAP + 1 Storage test dosyası + `3` shell testi, `storage/policies.sql` ve `functions/tally-v1/index.ts`. Tüm `25` migration ve `22` pgTAP + 1 Storage paketi (**`378` kontrol**) Docker/PostgreSQL 17.12’de çift kurulum + PostgREST + concurrency testleriyle exit `0` geçti; `2.000` sentetik kayıtla `EXPLAIN ANALYZE` (`entries_tracker_day_idx`) doğrulandı. | [`supabase/migrations/`](../../supabase/migrations), [`supabase/tests/`](../../supabase/tests), [`verify-database.sh`](../../supabase/verify-database.sh). |

---

## Bölüm A — Kod İçi Bağlantı, Veritabanı, Edge & UI/UX Eksikleri (Yerelde Kodlanabilir)

- [x] **Tamamlandı** (2026-12-12 · `flutter test test/milestone_m12_m15_test.dart` & tam `flutter test` `100/100`) **`GAP-A01` · Çift Yönlü Drift Sync Yazımı** *(PR-007, PR-009, PR-010)*
  - `DriftSyncOutboxStore.applyRemoteSnapshotItems()`, `applyRemoteChanges()` ve tombstone/conflict çözüm (`resolveConflictKeepLocal`, `dismissConflict`) akışları gerçek SQLite tablolarına (`localTrackers`, `localMetrics`, `localEntries`, `localEntryValues`, `localGoals`) bağlandı ve birim/entegrasyon testleriyle doğrulandı.

- [x] **Tamamlandı** (2026-12-12 · group_bootstrap_test + PG17, 378 kontrol ve PostgREST) **`GAP-A02` · Eksik Grup, Profil ve KVKK Rıza `tally_api.*` RPC’leri & İstemci Bağlantısı** *(PR-015, PR-017, PR-018, PR-019, PR-020, PR-023)*
  - *Tamamlanan:* [`20261212104000_group_core_profile_consent_rpc.sql`](../../supabase/migrations/20261212104000_group_core_profile_consent_rpc.sql) (`app_data.user_consents`, `app_data.group_nudges`, `profile_upsert_v1`, `consent_record_v1`, `group_create_v1`, `group_invite_create_v1`, `group_invite_preview_v1`, `group_join_by_token_hash_v1`, `group_leave_v1`, `group_list_v1`, `group_feed_v1`, `group_leaderboard_v1`, `group_nudge_v1`) ve [`group_core_profile_consent_rpc.sql`](../../supabase/tests/group_core_profile_consent_rpc.sql) pgTAP suite’i Docker PG17’de geçti (`verify-database.sh` exit `0`); [`supabase_group_gateway.dart`](../../app/lib/data/remote/supabase_group_gateway.dart), [`supabase_account_gateway.dart`](../../app/lib/data/remote/supabase_account_gateway.dart) ve [`hybrid_group_repository.dart`](../../app/lib/features/groups/hybrid_group_repository.dart) (`createGroup`, `leaveGroup`, `sendGentleNudge` + offline kuyruk) [`milestone_m12_m15_test.dart`](../../app/test/milestone_m12_m15_test.dart) ile test edildi.
  - [Başlangıç ve kuyruk testleri](../../app/test/group_bootstrap_test.dart) oturum kimliği, profil adı, grup listesi, akış ve sıralamayı doğruladı. Şifreli grup kuyruğu yeniden açılışta yüklenir. [RPC göçü](../../supabase/migrations/20261212110000_group_bootstrap.sql) oluşturma tekrarını aynı grup kimliğine bağlar.

- [ ] **`GAP-A03` · Supabase Storage Kovaları, Sunucu Rozet Türetme & Sync Retention Temizliği** *(PR-019, PR-021, PR-031)* — **Kısmen tamamlandı (2026-12-12):**
  - *Tamamlanan:* [`supabase/storage/policies.sql`](../../supabase/storage/policies.sql) (`avatars` 2 MiB + `exports` 50 MiB RLS kuralları), [`20261212105000_badges_and_sync_retention.sql`](../../supabase/migrations/20261212105000_badges_and_sync_retention.sql) (`user_badges`, `badges_recompute_v1`, `prune_expired_sync_state`) ve [`badges_and_sync_retention.sql`](../../supabase/tests/badges_and_sync_retention.sql) PG17 pgTAP doğrulamasından geçti.
  - [Storage sözleşmesi](../../supabase/storage/verify.sql) izole şemada iki sentetik hesapla 7/7 geçti. JPEG, PNG ve WebP metadata temizleme testleri geçti. Gerçek yükleme hattı ve bulut E2E açık.
  - *Kalan:* Bulut Supabase projesinde Storage bucket/policy dağıtımı (`GAP-C01`), sunucu `pg_cron` zamanlaması ve EXIF temizleme/kısa ömürlü imzalı export indirme uçtan uca bulut doğrulaması.

- [x] **Tamamlandı** (2026-12-12 · v1/v2/v3 → v4, foreign_key_check ve şifreli iki hesap testi) **`GAP-A04` · Drift v4 Şeması (Çok-Hesaplı Tam SQLite İzolasyonu)** *(PR-007, PR-011, PR-014)*
  - [Drift v4](../../app/drift_schemas/drift_schema_v4.json) içinde altı bölüm ve grup kuyruğu tutulur. [Hesap testleri](../../app/test/account_tracking_database_test.dart) aynı takip kimliğinde izolasyonu doğrular. Sahipsiz eski tercih kaydı yalnız misafir veritabanına alınır.

- [x] **Tamamlandı** (2026-12-12 · `flutter test` `100/100`) **`GAP-A05` · Kalıcı `SharedPreferences` Bağlaması & İlk Açılış Onboarding Akışı** *(PR-003, PR-011, PR-022)*
  - [`main.dart`](../../app/lib/main.dart) içinde `SharedPreferences` yüklemesi `appPreferencesProvider` ve `trackingExtrasPreferencesProvider` ile bağlandı; ilk açılışta `tally.onboarding_completed.v1` kontrolüyle [`OnboardingScreen`](../../app/lib/features/onboarding/onboarding_screen.dart) açılıp tamamlama kalıcılaştırıldı ve [`milestone_m12_m15_test.dart`](../../app/test/milestone_m12_m15_test.dart) ile doğrulandı.

- [x] **Tamamlandı** (2026-12-12 · `flutter test` `100/100`) **`GAP-A06` · Otomatik Sync, Uzak Yapılandırma Kapısı & Çakışma Çözümünün Outbox’a Bağlanması** *(PR-009, PR-010, PR-041)*
  - Açılış/`onResume` otomatik singleflight sync, `remoteConfigProvider` (`AppRemoteConfig` bakım/güncelleme banner kapısı) ve [`SyncController`](../../app/lib/features/sync/sync_controller.dart) -> [`DriftSyncOutboxStore`](../../app/lib/data/local/drift_sync_outbox_store.dart) çakışma çözüm bağlaması tamamlanıp [`milestone_m2_test.dart`](../../app/test/milestone_m2_test.dart) & [`milestone_m12_m15_test.dart`](../../app/test/milestone_m12_m15_test.dart) ile doğrulandı.

- [x] **Tamamlandı** (2026-12-12 · `flutter test` `100/100`) **`GAP-A07` · Hesap Silme Uçtan Uca Zinciri & Bildirim Tercihleri RPC Bağlantısı** *(PR-019, PR-020, PR-025)*
  - [`PrivacyDataScreen`](../../app/lib/features/account/privacy_data_screen.dart) hesap silme zinciri (`accountGatewayProvider.requestAccountDeletion` + yerel temizlik + `onSignOut`) ve [`NotificationPreferencesController`](../../app/lib/features/notifications/notification_controller.dart) -> `upsertNotificationPreferences` gateway bağlaması tamamlandı; widget/unit testleriyle doğrulandı.

- [x] **Tamamlandı** (2026-12-12 · `flutter test` `100/100`) **`GAP-A08` · Gerçek Dosya Dışa Aktarma & `RepaintBoundary` PNG Kart Paylaşımı** *(PR-019, PR-035)*
  - [`PrivacyDataScreen`](../../app/lib/features/account/privacy_data_screen.dart) JSON/CSV dosya yazımı (`path_provider` + pano yedek) ve [`share_card_dialog.dart`](../../app/lib/features/tracking/share_card_dialog.dart) içinde `RepaintBoundary` + `captureCardPngBytes()` (`89 50 4E 47` gerçek PNG bayt dizisi) testle doğrulandı.

- [ ] **`GAP-A09` · Supabase Edge Functions (`supabase/functions/`)** *(PR-009, PR-019, PR-025, PR-041)* — **Kısmen tamamlandı (2026-12-12):**
  - *Tamamlanan:* [`supabase/functions/tally-v1/index.ts`](../../supabase/functions/tally-v1/index.ts) Deno `/v1` HTTP adaptörü (`X-Request-Id`, tüm yanıtlarda `Cache-Control: private, no-store`, 256 KiB payload `413` sınırı, sabit 60 saniye pencereli `429` + `Retry-After`, OpenAPI hata zarfı) yazıldı.
  - Geçici Docker imajında Deno 11/11 geçti. [İşçiler](../../supabase/functions/_shared/workers.ts), [avatar metadata temizliği](../../supabase/functions/_shared/avatars.ts) ve [HTTP adaptörü](../../supabase/functions/tally-v1/handler.ts) yerel test kapsamındadır. Canlı servis bağlantıları bekliyor. Gerçek dağıtım ve staging yük testi açık.

- [x] **Tamamlandı** (2026-12-13 · `flutter test` `130/130`, WCAG AA & token denetimi) **`GAP-A10` · Tasarım Sistemi Semantik `TallyTokens` & `ThemeExtension` Token’ları** *(PR-003, PR-022)*
  - [`tally_tokens.dart`](../../app/lib/core/design/tally_tokens.dart) (`TallyTokens` v3.0 Dark-first Lime) ve [`app_theme.dart`](../../app/lib/app_theme.dart) içinde `TallySemanticColors` `ThemeExtension` renk tokenlarıyla (`success`, `warning`, `danger`, `info`, `neutral`, `disabled`, `skeleton`, `focusRing`) tanımlandı; WCAG AA kontrast denetimi [`ui_quality_audit_test.dart`](../../app/test/ui_quality_audit_test.dart) ile doğrulandı. Light mod `KD-17` ile ertelendi.

- [x] **Tamamlandı** (2026-12-12 · `flutter test` `100/100`) **`GAP-A11` · Ekran `#11` Trend Grafiği, Dönem Filtresi, Erişilebilir Veri Tablosu & Tam Ay Takvimi** *(PR-014, PR-022)*
  - [`insights_card.dart`](../../app/lib/features/tracking/insights_card.dart) içinde `7g`/`30g`/`90g` dönem filtreleri, Grafik <-> erişilebilir `Veri tablosu` geçişi (`no_data` ayrı gösterimli) ve `Ay Takvimi` eklendi; widget testleriyle doğrulandı.

- [x] **Tamamlandı** (2026-12-12 · `flutter test` `100/100`) **`GAP-A12` · Eksik Ekran / Alt Akışlar (`#02`, `#09`, `#10`, `#19`) & Uygulama İçi Destek** *(PR-003, PR-011, PR-015, PR-019, PR-020, PR-023)*
  - [`profile_consent_screen.dart`](../../app/lib/features/account/profile_consent_screen.dart) (`#02`/`#19` profil, amaç bazlı KVKK rızası & destek), [`quick_entry_sheet.dart`](../../app/lib/features/tracking/quick_entry_sheet.dart) (`#09`), [`entry_detail_screen.dart`](../../app/lib/features/tracking/entry_detail_screen.dart) (`#10`) eklendi ve [`main.dart`](../../app/lib/main.dart) / [`privacy_data_screen.dart`](../../app/lib/features/account/privacy_data_screen.dart) içerisine bağlanıp test edildi.

- [x] **Tamamlandı** (2026-12-13 · `flutter test` `130/130`, 5 ekran dark + 5 cihaz golden + UI kalite testleri) **`GAP-A13` · Mikro-UX, Durum Bileşenleri, v3.0 Cihaz Uyumluluğu & Golden Testler** *(PR-003, PR-009)*
  - *Tamamlanan:* [`state_banner.dart`](../../app/lib/core/state_banner.dart) (`StateBanner`, `TallySkeleton`), [`typed_entry_dialog.dart`](../../app/lib/features/tracking/typed_entry_dialog.dart) (`PopScope` taslak çıkış onayı), [`DESIGN.md`](../../DESIGN.md) v3.0 bileşenleri (sıfır-`BackdropFilter` 4-sekme + ayrık `60×60` lime `+` `GlassTabBar`, Android 15 edge-to-edge + düşük RAM/high-contrast `#1B1D25`, `1.0–1.3` metin ölçeği kırpma, Reduce Motion fade, `560dp` tablet sınırı, `TallyResponsiveGrid`, `TallyHaptics`, `GroupsScreen` geri oksuz kök düzen) eklendi.
  - [5 ekran golden testi](../../app/test/screens_golden_test.dart), [5 cihaz golden CI matrisi](../../app/test/device_matrix_golden_test.dart), [UI kalite & dayanıklılık testleri](../../app/test/ui_quality_audit_test.dart) ve [PNG dosyaları](../../app/test/goldens/) Flutter CI komutuna dahildir; yerelde `130/130` geçti. Uzak CI çalışması ve fiziksel cihaz testi (`GAP-C03`) bekliyor.

- [x] **Tamamlandı** (2026-12-12 · iana_test, 23/25/24 saat ve izin reddi, Xcode ve Gradle) **`GAP-A14` · Gerçek IANA `timezone` Veritabanı & OS Yerel Bildirim Zamanlayıcısı** *(PR-011, PR-013, PR-025)*
  - [IANA testleri](../../app/test/iana_test.dart) New York ve İstanbul takvimini, [yerel zamanlayıcı](../../app/lib/features/notifications/local_reminders.dart) izin reddinde uygulama içi gösterimi kapsar. Fiziksel teslim testi GAP-C03 kapsamındadır.

---

## Bölüm B — Native iOS / Android & Yerel Docker / Supabase Doğrulaması (Yerel Makinede Kapatılabilir)

- [x] **Tamamlandı** (2026-12-12 · `TALLY_TEST_POSTGREST=1 bash supabase/verify-database.sh` exit `0`, `22` pgTAP + 1 Storage dosyası / `378` kontrol PASS) **`GAP-B01` · Docker / PostgreSQL / Yerel Supabase Veritabanı Doğrulaması** *(PR-004, PR-006, PR-009, PR-012, PR-018, PR-019, PR-030, PR-035)*
  - PostgreSQL 17.12 çift kurulum şema diff’i boş, `25` migration + `22` pgTAP + 1 Storage (`378` test) + `concurrent_invite.sh` + `concurrent_sync.sh` + `sync_read_postgrest.sh` tümü exit `0` ile geçti. Sentetik `2.000` kayıt üzerinde `EXPLAIN (ANALYZE, COSTS OFF)` sorgusu `Bitmap Index Scan on entries_tracker_day_idx` (`0.139 ms`) kullandı *(tam `100k` staging yük ölçümü `GAP-C01` kapsamında açık)*.

- [ ] **`GAP-B02` · iOS `PrivacyInfo.xcprivacy` ve `Runner.entitlements`** *(PR-026, PR-028)* — **Kısmen tamamlandı (2026-12-12):**
  - *Tamamlanan:* [`PrivacyInfo.xcprivacy`](../../app/ios/Runner/PrivacyInfo.xcprivacy) ve [`Runner.entitlements`](../../app/ios/Runner/Runner.entitlements) valid plist biçiminde oluşturuldu.
  - İmzasız Runner.xcarchive içinde TallyWidget.appex, NSSupportsLiveActivities ve PrivacyInfo.xcprivacy doğrulandı. Android prod release AAB derlendi. İmzalı iOS arşivi GAP-C06 kapsamında bekliyor.

- [ ] **`GAP-B03` · iOS & Android Grup Davet Deep Link Yapılandırması** *(PR-015, PR-020, PR-026)* — **Kısmen tamamlandı (2026-12-12):**
  - *Tamamlanan:* [`Info.plist`](../../app/ios/Runner/Info.plist) içine `tally` URL scheme, [`AndroidManifest.xml`](../../app/android/app/src/main/AndroidManifest.xml) içine `tally://invite` ve `https://tallyapp.dev/invite` intent filter eklendi.
  - [Bağlantı testi](../../app/test/group_bootstrap_test.dart) izinli alan adı, token harfleri ve kullanıcı onayından sonra katılımı doğruladı. Alan adında AASA ve assetlinks.json yayını ile cihaz yönlendirmesi bekliyor.

- [x] **Tamamlandı** (2026-12-12 · assembleDevDebug, assembleStagingDebug ve flutter build apk --release --flavor prod, R8 mapping.txt) **`GAP-B04` · Android `POST_NOTIFICATIONS`, Release R8/ProGuard & `dev/staging/prod` Flavor’ları** *(PR-025, PR-026)*
  - *Tamamlanan:* [`AndroidManifest.xml`](../../app/android/app/src/main/AndroidManifest.xml) (`POST_NOTIFICATIONS`), [`proguard-rules.pro`](../../app/android/app/proguard-rules.pro) ve [`build.gradle.kts`](../../app/android/app/build.gradle.kts) (`env` flavor’ları `dev`/`staging`/`prod`, `isMinifyEnabled = true`, `isShrinkResources = true`) güncellendi.
  - SDK 37 ile üç APK derlendi. aapt2 ile bildirim izni, alıcı ve davet filtreleri kontrol edildi. Mağaza imzası GAP-C06 kapsamındadır.

- [x] **Tamamlandı** (2026-12-12 · Xcode ve Gradle, 19 iOS ikon girdisi, 3 splash ve 10 Android PNG boyut kontrolü) **`GAP-B05` · Özel Uygulama İkonu ve Açılış Ekranı (Splash Screen)** *(PR-003, PR-026, PR-028)*
  - Tally çetele işareti, açık/koyu zemin ve tüm yoğunluklar [iOS](../../app/ios/Runner/Assets.xcassets/) ve [Android](../../app/android/app/src/main/res/) paketlerine eklendi.

- [ ] **`GAP-B06` · V1 Widget ve Kilit Ekranı** *(PR-013, PR-022 · KD-16)* — **Kısmen tamamlandı (2026-12-12)**
  - [Widget bağlantıları](../../app/lib/features/tracking/native_actions.dart) ile +1, başlat ve bitir eylemleri V1 kapsamında. [Drift ve outbox testi](../../app/integration_test/mobile_tracking_test.dart) iPhone 18 Pro simülatöründe ve Android API 36 emülatöründe geçti. Fiziksel widget, kilit ekranı ve force-stop kanıtı bekliyor.
  - [WidgetKit ve Live Activity](../../app/ios/TallyWidget/TallyWidget.swift), [Glance](../../app/android/app/src/main/kotlin/dev/tallyapp/tally/TallyWidget.kt) ve Android kronometre bildirimi derlendi. Entegrasyon testi URI akışını enjekte eder. Gerçek başlatıcıya dokunma ve OS bildirim teslimi fiziksel cihazda bekliyor.

---

## Bölüm C — Bulut Altyapı, Fiziksel Cihaz, Operasyon, Hukuk & Mağaza Geçitleri (Dış Hesap / Donanım / Onay Gerektirir)

- [ ] **`GAP-C01` · Bulut Supabase `staging` ve `prod` Projeleri (EU)** *(PR-004, PR-026, PR-041)*
  - Ayrı `staging` ve `prod` Supabase projelerinin AB bölgesinde kurulması, PgBouncer/pooler yapılandırması, `supabase db push --remote`, `API-08` staging contract smoke koşusu ve `429` rate-limit yük testi.
- [ ] **`GAP-C02` · Dış Hesaplar, OAuth, Push, Alan Adı & Telemetri** *(PR-020, PR-025, PR-026)*
  - Apple Developer (`$99/yıl`), Google Play Console (`$25`), canlı Sign in with Apple / Google OAuth, işlem e-postası SMTP + DNS (`SPF`/`DKIM`/`DMARC`), FCM & APNs sertifikaları, üretim alan adı (`Gizlilik Politikası` + `Hesap Silme` web sayfaları + `assetlinks.json` / `apple-app-site-association`), PII temizlemeli Crash/Analitik (Sentry / Crashlytics).
- [ ] **`GAP-C03` · 4 Fiziksel Cihaz Doğrulaması (2 iOS + 2 Android, release build)** *(PR-002, PR-008, PR-010, PR-013, PR-022, PR-024)*
  - Gerçek cihazda yerel kayıt hızı **p95 < 300 ms** (soğuk/sıcak ayrı), 100 offline kayıt + force-stop, 2 cihaz eşzamanlı düzenleme/silme (409 & delete-wins), arka plan/saat değişimli kronometre, eski imzalı paketten yükseltme, VoiceOver + TalkBack erişilebilirlik ve 2 grup / 5 rol sızıntı testi.
- [ ] **`GAP-C04` · Operasyon, Yedekleme, Göç & Güvenlik Tatbikatları** *(PR-021, PR-027, PR-039)*
  - RPO/RTO sahibi ve bütçe kararı, izole `prod` restore + `deletion_ledger` replay tatbikatı, N/N-1/N-2 expand->backfill->contract staging dry-run, moderasyon/incident runbook tabletop provası, SBOM/lisans/zafiyet taraması ve harici pentest imzası.
- [ ] **`GAP-C05` · Hukuk & Ürün Sahibi Kararları (`Q-01`–`Q-06`)** *(PR-002, PR-023, PR-028)*
  - Ekip/kapasite (`Q-01`), bütçe (`Q-02`), hedef ülke/pazar (`Q-04`), marka/uygulama adı/alan adı (`Q-06`), KVKK/GDPR avukat onayı ([`gizlilik-ve-aydinlatma-taslagi.md`](../compliance/gizlilik-ve-aydinlatma-taslagi.md) ve [`kullanim-kosullari-taslagi.md`](../compliance/kullanim-kosullari-taslagi.md) içindeki köşeli parantezlerin kapanması, yurt dışı aktarım mekanizması, `18+` / yaş politikası, VERBİS).
- [ ] **`GAP-C06` · Mağaza Dağıtımı & Aşamalı Pilot Geçişleri** *(PR-026, PR-028, PR-029, PR-040)*
  - İmzalı `.ipa` & `.aab`, Apple App Privacy + Play Data Safety + Health deklarasyonları, izole App Review demo hesabı, TR/EN mağaza görselleri → Internal Alpha (`>=200` oturum, crash-free `>=%99`) → Closed Beta (3 pilot grup / 4 hafta retention `>=%50` + Play yeni hesap kuralı `>=12` testçi / `>=14` gün) → Public Beta / Aşamalı Production rollout (`%10 -> %50 -> %100`).
- [ ] **`GAP-C07` · Ertelenen V1.x / V2 Faz Kapıları** *(PR-032, PR-034, PR-036, PR-037, PR-038, PR-042)*
  - Ürün sahibi & hukuk/sağlayıcı onayına bağlı gelecek kapsam: HealthKit / Health Connect (`Q-08`), ücretli katman + StoreKit / Play Billing (`Q-11`), V1/V2 moderatör & admin web paneli, V2.2+ onaylı/açık topluluklar, herkese açık profil, serbest metin yorum, kurumsal, Garmin / Google Health / Strava kişisel entegrasyonu (`Q-07`, `Q-10`, `Q-12`).

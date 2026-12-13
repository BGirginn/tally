# Test Stratejisi

**Kural:** Simülatör/otomatik test sonuçları, **gerçek cihaz** ve **gerçek kullanıcı** testlerinin yerine sayılmaz; raporlarda ayrı sütunlarda tutulur.

| Test türü | Kapsam | Araç (öneri) | Ne zaman | Çıkış kapısı |
|---|---|---|---|---|
| Unit | Doğrulayıcılar, birim dönüşümü, hedef/istatistik hesapları, streak | `flutter_test`, `mocktail` | Her PR | Kapsam: domain ≥%85 |
| Integration | Repository + Drift + sync (sahte sunucu) | `integration_test` | Her PR (hızlı alt küme) | |
| API | RPC sözleşmeleri, hata kodları | SQL/pgTAP veya Supabase test + Dart client | Her migrasyon | |
| Database | Constraint, trigger, rollup doğruluğu (property-based: rastgele kayıt dizileri → rollup = ham toplam) | pgTAP / SQL | Her migrasyon | |
| **Permission** | Kullanıcı × grup × rol × paylaşım matrisi; sızıntı = 0; sensitive paylaşım engeli; entegrasyon izin matrisi | pgTAP + üretici betik | Her PR (RLS değişince zorunlu) | **Release engelleyici** |
| E2E | F1–F8 akışları | `integration_test` + Patrol/Maestro [?] | Gece + release | Kritik akışlar yeşil |
| UI | Golden testler (TR/EN, açık/koyu, büyük yazı) | golden_toolkit [?] | PR | |
| Offline sync | Ağ kesme, yarı gönderilmiş batch, saat kayması, çift gönderim, uygulama öldürme | Otomatik + **gerçek cihaz** | Her sürüm | 0 kayıp, 0 mükerrer |
| Security | RLS fuzz, bağımlılık taraması, sır taraması, davet token brute-force | CI araçları | Haftalık + release | Yüksek bulgu 0 |
| Performance | Kayıt <300 ms, Bugün ekranı soğuk açılış, 10k kayıtlı listede kaydırma | Profiler, **gerçek cihaz** | Alpha/Beta | |
| Load | 100/1k/10k eşzamanlı sanal kullanıcı; sıralama RPC'leri | k6 [?] | V1.0 öncesi | p95 hedefleri [T: sıralama <500 ms] |
| Gerçek cihaz | En az 2 iOS (biri eski) + 2 Android (biri düşük donanım) | Fiziksel | Alpha → | Matris tablosu |
| UX testi | 5 kullanıcı, F1/F2/F3 görevleri, süre ölçümü | Gözlem | Discovery + Beta | İlk kayıt <90 sn medyan |
| Erişilebilirlik | VoiceOver/TalkBack, büyük yazı | Manuel | Beta | Kritik akışlar kullanılabilir |

## Test verisi
Seed üreticisi: N kullanıcı, M grup, rastgele rol/paylaşım; zaman dilimi uçları (UTC±14, DST geçişi); eksik/sıfır/düzenlenen kayıtlar.

## Dağıtım testi kanalları
TestFlight (dahili → harici) ve Google Play Internal/Closed testing; kapalı beta geri bildirimi haftalık form + davranış metrikleri (PII'sız).

## CI/CD
GitHub Actions: lint + unit + integration + DB/permission testleri her PR; gece E2E; release dalında imzalı derleme (Fastlane) → TestFlight/Internal. Sürüm: SemVer + build numarası.

## Gözlemlenebilirlik
Crash raporlama (Sentry/Crashlytics), performans izleri, sync başarı oranı metriği, sunucu hata oranı; uyarı eşikleri (sync hata >%2, crash-free <%99).

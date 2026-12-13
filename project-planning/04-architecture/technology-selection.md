# Teknoloji Seçimi

**Öneri (tek, net): Flutter + Supabase (PostgreSQL, EU) + Drift (yerel SQLite) + Riverpod.** Karar: D-002, D-003, D-005.

## Mobil
| Kriter (ağırlık) | Flutter | React Native/Expo | Native Swift+Kotlin |
|---|---|---|---|
| Tek geliştirici hızı (5) | **5** | 4 | 1 |
| iOS+Android tek kod (5) | **5** | 5 | 1 |
| Sağlık/sensör (HealthKit, Health Connect) (4) | 3 (paket + platform kanalı; paket kalitesi doğrulanmadı [?]) | 3 | **5** |
| Offline DB (4) | **4** (Drift olgun [?]) | 4 | 5 |
| Test edilebilirlik (3) | **5** | 4 | 4 |
| Bakım (4) | **4** | 3 | 2 (iki kod tabanı) |
| UI ince kontrol (3) | **5** | 4 | 5 |
**Sonuç:** Flutter. Sağlık entegrasyonu V1x'te kısmen platform kanalı (Swift/Kotlin ince köprü) gerektirebilir; kabul edilen risk. Native yalnızca V2'de GPS/arka plan ihtiyacı kanıtlanırsa.
*Varsayım A-03:* geliştirici Apple Silicon Mac'e ve Flutter/Riverpod aşinalığına sahip (iOS derleme zorunluluğu).

## Backend
| Kriter | Supabase | Firebase | Özel (Go/Rust+PG) |
|---|---|---|---|
| Ilişkisel veri, SQL toplama, liderlik tabloları | **Postgres: doğal** | Firestore: toplama zayıf, pahalı okuma | Postgres |
| Yetkilendirme (grup izolasyonu) | **RLS** | Security Rules (karmaşık sorgularda zor) | Elle |
| Offline sync | Elle (Drift+outbox) | **Firestore yerleşik** | Elle |
| Lock-in | **Düşük (standart PG, self-host)** | Yüksek | Yok |
| Operasyon yükü | Düşük | Düşük | **Yüksek** |
| Maliyet öngörüsü | Doğrulandı: Pro $25 + kullanım [D] | İstek başına, öngörmesi zor [?] | Sabit sunucu |
**Sonuç:** Supabase. Firebase'in offline avantajı, bu ürünün ağır toplama/sıralama ihtiyacıyla dengelenmez. Özel backend erken optimizasyon.

## Veritabanı
PostgreSQL (Supabase). Firestore reddedildi (çoklu boyutlu toplama/grup sıralaması). Başka motor (ClickHouse vb.) yalnızca >1M MAU analitik ihtiyacında.

## Yan kararlar
| Alan | Seçim | Not |
|---|---|---|
| State | Riverpod | Test edilebilir, bağımlılık enjeksiyonu |
| Yönlendirme | go_router | Derin bağlantı (davet) |
| Yerel DB | Drift | Tip güvenli SQL; migrasyon |
| Model | freezed + json_serializable | |
| Push | FCM + APNs | Ücretsiz katman [?] |
| Crash/log | Sentry veya Firebase Crashlytics | Karar Beta öncesi; PII yok |
| Analitik | PostHog (EU) | Gizlilik: sağlık/ölçüm değeri olayı gönderilmez |
| CI/CD | GitHub Actions + Fastlane | |
| Mimari | Özellik-önce (feature-first) + katmanlı | |

## Risk ve geri dönüş
Supabase'ten çıkış: standart Postgres dökümü; Auth kullanıcıları dışa aktarılabilir. Sync katmanı (Drift) arka uçtan bağımsız → backend değişimi istemci UI'sını etkilemez.

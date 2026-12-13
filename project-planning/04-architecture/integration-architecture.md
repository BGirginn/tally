# Entegrasyon Mimarisi (Adapter)

## İlkeler
1. Çekirdek **hiçbir entegrasyona bağımlı değil** (FR; MVP'de sıfır).
2. Dış veri `external_records` olarak **ham halde** saklanmaz (Strava'da 7 gün sınırı, Apple'da iCloud yasağı vb.); normalize edilip `entries` (source=device/external) yazılır, ham yük gerekirse kısa TTL.
3. Her adapter **Entegrasyon Kimlik Kartı** ile gelir (`integration-research.md`).

## Adapter sözleşmesi (arayüz, kavramsal)
```
IntegrationAdapter {
  id, capabilities{ read, webhook, backfill },
  allowedUses{ personal, groupVisible, leaderboard },   // hukuki karttan
  connect(user) -> Connection
  disconnect(connection, deleteImported: bool)
  pull(connection, since) -> [ExternalActivity]
  mapToEntries(ExternalActivity, trackerMapping) -> [EntryDraft]
}
```
## İki çalışma modu
| Mod | Nerede çalışır | Örnek | Gerekçe |
|---|---|---|---|
| **On-device** | İstemci | HealthKit, Health Connect | Veri cihazda; sunucuya yalnızca kullanıcının paylaştığı özet gider |
| **Cloud** | Edge Function + webhook | Garmin, Google Health API, Strava | OAuth token şifreli (Supabase Vault [?]), webhook doğrulama |

## Mükerrer kayıt önleme
`UNIQUE(user_id, source, external_id)`; aynı aktivite iki kaynaktan gelirse (ör. Garmin→Health Connect + doğrudan) **kaynak önceliği** + zaman/mesafe benzerliğiyle `duplicate_of` işaretlenir, kullanıcı birleştirir. Yeniden senkronda `external_id` idempotent upsert.

## Bağlantı kesme ve veri sahipliği
`disconnect`: kullanıcıya iki seçenek — "içe aktarılanları tut / sil"; token iptal; sunucudaki ham veri silinir; paylaşılmış gruplarda tutulan kayıtlar seçime göre kalır/silinir.

## Paylaşım izin matrisi (kod olarak zorunlu)
`allowedUses.groupVisible=false` ise (ör. Strava) bu kaynaklı kayıtlar için `entry_shares` insert'i DB trigger'ı ile **reddedilir**. Böylece UI hatası bile sözleşmeyi ihlal edemez.

## Senkron
Cloud: webhook + günlük uzlaştırma işi (kaçan olay). On-device: uygulama açılışı + arka plan gözlemci (platform sınırları: iOS arka plan teslimi garantisiz [Ç]).

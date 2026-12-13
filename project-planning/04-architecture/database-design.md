# Veritabanı Tasarımı

## Dinamik ölçüm saklama: karşılaştırma
| Kriter | İlişkisel (tracker başına tablo) | Saf JSONB | Klasik EAV (her şey metin) | **Hibrit: tipli değer tablosu + rollup (seçilen)** |
|---|---|---|---|---|
| Esneklik | Düşük (DDL gerekir) | Yüksek | Yüksek | Yüksek |
| Bütünlük/doğrulama | Yüksek | Zayıf (şema dışı) | Zayıf | **Orta-yüksek** (tip kolonları + CHECK + metrik tanımı) |
| Toplama performansı | Yüksek | Orta (ifade indeksi gerekir) | Düşük | **Yüksek** (rollup) |
| İndeksleme | Kolay | GIN/ifade, karmaşık | Çok satır | Basit B-tree |
| İstatistik SQL | Kolay | Zor | Zor | **Kolay** |
| Göç/sürümleme | Zor | Kolay | Kolay | Kolay |
**Karar (D-004):** `entry_values`'ta tipli kolonlar (`value_num`, `value_text`, `value_bool`, `value_ts`, `value_json`) — metrik tipine göre yalnız biri dolu; JSONB yalnızca **tanım yapılandırması** ve nadir karmaşık tip (checklist) için. Sıralama/istatistik `rollups_daily`'den.

## ER diyagramı (mantıksal)
```mermaid
erDiagram
  PROFILES ||--o{ MEMBERSHIPS : has
  GROUPS ||--o{ MEMBERSHIPS : has
  GROUPS ||--o{ TRACKERS : scopes
  PROFILES ||--o{ TRACKERS : owns
  TRACKER_TEMPLATES ||--o{ TRACKERS : seeds
  TRACKERS ||--o{ METRICS : defines
  TRACKERS ||--o{ PARTICIPATIONS : joined_by
  PROFILES ||--o{ PARTICIPATIONS : joins
  PROFILES ||--o{ ENTRIES : logs
  TRACKERS ||--o{ ENTRIES : receives
  ENTRIES ||--o{ ENTRY_VALUES : has
  METRICS ||--o{ ENTRY_VALUES : typed_by
  ENTRIES ||--o{ ENTRY_SHARES : shared_to
  TRACKERS ||--o{ ENTRY_SHARES : target
  ENTRIES ||--o{ ROLLUPS_DAILY : aggregates
  TRACKERS ||--o{ GOALS : targeted_by
  GOALS ||--o{ GOAL_PARTICIPANTS : has
  GROUPS ||--o{ FEED_EVENTS : emits
  FEED_EVENTS ||--o{ REACTIONS : receives
  GROUPS ||--o{ EVENTS : plans
  EVENTS ||--o{ EVENT_RSVPS : has
  PROFILES ||--o{ INTEGRATIONS : connects
  INTEGRATIONS ||--o{ EXTERNAL_RECORDS : imports
  PROFILES ||--o{ NOTIFICATIONS : receives
  PROFILES ||--o{ BLOCKS : creates
  PROFILES ||--o{ REPORTS : files
  PROFILES ||--o{ USER_ACHIEVEMENTS : earns
```
Sadeleştirmeler (istenen 26 varlıktan): `ActivityRecords+MetricValues → entries+entry_values`; `RecordShares → entry_shares`; `TrackerParticipants → participations`; `GoalContributions` **saklanmaz** (hesaplanır); `Leaderboards` **saklanmaz** (view/RPC; cache opsiyonel); `Permissions` = rol enum + RLS; `SyncJobs` yalnızca V1x (cloud entegrasyon); `AuditLogs` yalnızca güvenlik olayları.

## Çekirdek tablo taslağı (konsept DDL, üretim kodu değil)
```sql
profiles(id uuid pk = auth.uid, display_name, avatar_path, tz text, unit_system, week_start smallint, locale, created_at, deleted_at)
groups(id uuid pk, name, kind, tz text, rules text, competition_default bool default false, created_by, created_at)
memberships(group_id, user_id, role enum(owner,admin,moderator,member), status, joined_at, pk(group_id,user_id))
invites(id, group_id, token_hash, expires_at, max_uses, uses)

trackers(id uuid pk, scope enum(user,group), owner_user_id, group_id, template_id, name, privacy_class enum(normal,sensitive),
         competition_enabled bool default false, min_trust smallint, archived_at, version int)
metrics(id uuid pk, tracker_id, key, label, type enum(...), unit_display, agg_default, aggs_allowed text[], groupable bool,
        vmin numeric, vmax numeric, required bool, sensitive bool, position int, config jsonb)
participations(tracker_id, user_id, share_policy enum(all,manual), joined_at, pk(tracker_id,user_id))

entries(id uuid pk /*client UUIDv7*/, user_id, tracker_id, occurred_at timestamptz, tz text, local_date date,
        source enum(manual,timer,import_csv,device,external), trust smallint, external_id text, note text,
        version int, edited_at, created_at, updated_at, deleted_at,
        unique(user_id, source, external_id) where external_id is not null)
entry_values(entry_id, metric_id, value_num numeric, value_text text, value_bool bool, value_ts timestamptz, value_json jsonb, pk(entry_id,metric_id))
entry_shares(entry_id, target_tracker_id, shared_at, pk(entry_id,target_tracker_id))   -- hedef: group-scope tracker

rollups_daily(user_id, tracker_id, metric_id, local_date, sum numeric, cnt int, min numeric, max numeric, last_value numeric, last_at timestamptz, pk(...))
group_rollups_daily(group_tracker_id, user_id, metric_id, group_local_date date, sum, cnt, min, max, last_value, pk(...))

goals(...bkz. goal-engine) ; goal_participants(goal_id, user_id)
feed_events(id, group_id, type, actor_id, ref_id, created_at) ; reactions(event_id, user_id, emoji)
achievement_rules, user_achievements, notifications(id,user_id,type,payload jsonb,read_at), blocks, reports,
events, event_rsvps, integrations(user_id, provider, status, token_ref), external_records(...)
```
## Sahiplik, paylaşım, silme, mükerrer (D-014)
- **Sahip:** `entries.user_id` her zaman yazar. Kayıt **bir kez** yazılır; gruplara `entry_shares` ile **bağlanır** (kopya yok → tekrar girme yok, tek doğruluk kaynağı).
- **Paylaşım kontrolü:** `participations.share_policy=all` yeni kayıtları o gruba otomatik paylaşır; `manual` her kayıtta çip. Üye bir kaydın paylaşımını sonradan silebilir.
- **Düzenleme:** kaydın değişimi paylaşılan tüm gruplarda yansır (aynı satır). Düzenleme işareti grup görünümünde.
- **Silme:** soft delete + tombstone; paylaşımlar cascade; rollup yeniden hesaplanır; 30 gün sonra fiziksel silme.
- **Gruptan ayrılma:** seçim `keep` (katkı kalır, anonim değil, üye adıyla) / `remove` (`entry_shares` o grup için silinir). Varsayılan `remove`.
- **Mükerrer:** istemci UUIDv7 + `ON CONFLICT DO UPDATE WHERE version <` ; dış kayıtlar `(user_id, source, external_id)` benzersiz.

## İndeksler
`entries(user_id, local_date desc)`, `entries(tracker_id, occurred_at desc)`, `entry_shares(target_tracker_id, entry_id)`, `rollups_daily(tracker_id, local_date)`, `group_rollups_daily(group_tracker_id, group_local_date)`, `memberships(user_id)`. Kayıt büyümesi: ~1 KB/entry (indeksle) [T]; **>50M satırda** `entries`'i aya göre bölümleme (partitioning).

## Yedek ve geri dönüş
Günlük yedek 7 gün (Pro, doğrulandı [D]); PITR ek ücretli (≈$100/ay, ikincil kaynak [D]) → Beta sonrası açılır; üç aylık geri yükleme tatbikatı.

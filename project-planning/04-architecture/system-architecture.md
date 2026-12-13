# Sistem Mimarisi

**İlke:** Modüler monolit. Tek Postgres veritabanı + Supabase servisleri + Edge Functions. Mikroservis yok (D-012). Motorlar (Tracking, Goal, Statistics, Social, Achievement, Integration) **mantıksal modüller**dir: Postgres şeması/fonksiyonları + Flutter domain katmanı.

## Bileşen diyagramı
```mermaid
flowchart LR
  subgraph Client[Flutter istemci]
    UI[UI / Riverpod] --> DOM[Domain: engines]
    DOM --> LDB[(Drift / SQLite)]
    DOM --> OUT[Outbox + Sync]
    DOM --> HLTH[Health adapter V1x]
  end
  OUT <--> API[Supabase PostgREST + RPC]
  UI <--> AUTH[Supabase Auth]
  subgraph SB[Supabase / EU]
    API --> PG[(PostgreSQL + RLS)]
    AUTH --> PG
    PG --> CRON[pg_cron: rollup, digest, goal rollover]
    PG --> RT[Realtime: feed opsiyonel]
    EDGE[Edge Functions] --> PG
    STG[Storage: avatar, export]
  end
  EDGE --> FCM[FCM / APNs]
  EDGE --> EXT[Entegrasyon API'leri V2]
  ADMIN[Admin/Moderasyon web — V1] --> API
```

## Sistem sorumlulukları
| Sistem | Sorumluluk | Uygulama yeri | MVP |
|---|---|---|---|
| Authentication | Oturum, sağlayıcılar, token yenileme | Supabase Auth | ✓ |
| User Management | Profil, tercihler, silme/dışa aktarma | `profiles` + RPC | ✓ |
| Group Management | Grup, üyelik, davet, roller | `groups`, `memberships`, RPC | ✓ |
| Universal Tracking Engine | Tracker/metrik tanımı, kayıt, doğrulama | Şema + Dart doğrulayıcı + DB constraint | ✓ |
| Goal Engine | Hedef tanımı, ilerleme hesabı | `goals` + SQL fonksiyonları | ✓ |
| Statistics Engine | Rollup, dönem karşılaştırma, rekor, streak | `rollups_daily` + SQL view/RPC | ✓ |
| Social Engine | Akış, reaksiyon, sıralama, güven seviyeleri | RPC + views | ✓ (akış, sıralama) |
| Achievement Engine | Kural tabanlı rozet | `achievement_rules` + cron | V1 |
| Integration Engine | Adapter'lar, sync işleri, mükerrer önleme | İstemci (sağlık) + Edge (bulut) | V1x |
| Event Management | Etkinlik/RSVP | `events` | V1x |
| Notification System | Push, tercihler | Edge + FCM/APNs | ✓ temel |
| Permission System | Rol + RLS + paylaşım | RLS politikaları + helper fonksiyonlar | ✓ |
| Data Synchronization | Offline-first | Drift + outbox + RPC | ✓ |
| Background Jobs | Rollup, özet, temizlik | pg_cron + Edge | ✓ |
| File Storage | Avatar, dışa aktarma dosyası | Supabase Storage | ✓ |
| Admin & Moderation | Rapor kuyruğu, kısıtlama | Basit web panel | V1 (engelle/şikâyet MVP) |

## Kritik veri akışı: kayıt → grup sıralaması
```mermaid
sequenceDiagram
  participant C as İstemci
  participant L as Drift
  participant R as RPC log_entry
  participant P as Postgres
  C->>L: entry + values + shares (tek transaction)
  L->>R: outbox gönder (client_id = UUIDv7)
  R->>P: upsert entries/values/shares (idempotent)
  P->>P: trigger: rollups_daily güncelle (kullanıcı+tracker+metrik+gün)
  P-->>C: pull cursor ile değişiklik
  C->>P: get_leaderboard(group, tracker, metric, period, criterion)
```

## Çevrimdışı senkron (D-005)
- Yerel kaynak: UI her zaman Drift'ten okur.
- Yazma: `outbox` tablosu; sıralı, tekrar denenebilir; sunucu `client_id` ile idempotent upsert.
- Çekme: `updated_at` + `seq` imleci; silme için `deleted_at` tombstone.
- Çakışma: kayıtlar tek yazarlı → son yazan kazanır (alan bazlı değil, kayıt bazlı `version`). Tanım düzenlemeleri `version` karşılaştırır, çatışmada kullanıcıya sorulur.
- Saat: `occurred_at` istemci; sunucu `received_at`. Aşırı gelecek zamanlı kayıtlar reddedilir (>24 sa).

## Dağıtım ve ortamlar
`dev` (yerel Supabase CLI + Docker) → `staging` (ayrı Supabase projesi) → `prod`. Migrasyonlar SQL dosyası, CI'da uygulanır. Bölge: EU (Frankfurt) [Ç, KVKK aktarım analizi gerekli].

## Ölçeklenme eşikleri (çıkarım [Ç])
~100K MAU'ya kadar tek Postgres yeterli (okuma ağırlıklı, rollup tabanlı sıralama). Eşik yaklaşınca: okuma replikası, materialized sıralama, bildirim kuyruğunu ayırma. Mikroservis ancak kanıtlı darboğazda.

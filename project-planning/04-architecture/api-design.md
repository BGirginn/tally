# API Tasarımı

Yaklaşım: Supabase **PostgREST (CRUD, RLS korumalı)** + **Postgres RPC** (iş kuralı) + **Edge Functions** (üçüncü taraf, push). İstemci ASLA servis anahtarı taşımaz.

## RPC sözleşmeleri (MVP)
| RPC | Girdi | Çıktı | Kurallar |
|---|---|---|---|
| `sync_push(batch)` | `[{entry, values[], shares[], op: upsert|delete, version}]` | `[{id, status: ok|conflict|rejected, server_version, reason}]` | Idempotent; üye olmayan gruba paylaşım → `rejected` |
| `sync_pull(since_seq, limit)` | imleç | `{changes[], deleted[], next_seq}` | Yalnızca erişilebilir satırlar |
| `create_group(name, tz, kind)` | | `group` | Çağıran owner |
| `create_invite(group_id, ttl, max_uses)` | | `{url}` | Yalnızca admin+; token hash saklanır |
| `join_group(token)` | | `{group, trackers[]}` | Süre/limit/engel kontrolü |
| `leave_group(group_id, contributions: keep|remove)` | | ok | Owner ise devir şart |
| `set_participation(tracker_id, share_policy)` | | ok | |
| `share_entry(entry_id, tracker_ids[])` / `unshare_entry(...)` | | ok | Sensitive/izin matrisi kontrolü (D-007, D-010) |
| `get_leaderboard(group_id, tracker_id, metric_id, period, criterion)` | | `[{user, value, rank, trust_mix, edited_flag}]` | Rekabet kapalıysa boş + neden |
| `get_group_summary(group_id, period)` | | toplamlar, katkı dağılımı | |
| `get_user_stats(tracker_id, period, compare)` | | seri, toplam, değişim | |
| `goal_progress(goal_id, as_of)` | | `{value, pct, status}` | |
| `export_data()` | | async iş → imzalı URL | |
| `delete_account()` | yeniden doğrulanmış oturum | ok | owner kontrolü |
| `report_content(target, reason)`, `block_user(id)` | | ok | |

## Edge Functions
`send_push` (kuyruktan), `weekly_digest` (cron), `export_builder`, (V1x+) `integration_webhook_<provider>`.

## Hata sözleşmesi
`{code, message_key, details}`: `permission_denied`, `not_member`, `version_conflict`, `validation_failed:<field>`, `rate_limited`, `sharing_forbidden:<reason>`. İstemci `message_key` ile yerelleştirir.

## Sürümleme ve uyumluluk
RPC adlarına sürüm eki (`..._v1`); eski istemciler için en az 2 sürüm desteği; zorunlu güncelleme bayrağı (`min_supported_build`).

## Yetkilendirme modeli
| Rol | Yetenek |
|---|---|
| owner | Her şey; grubu silme, devir |
| admin | Üye/davet/tracker/hedef/kurallar |
| moderator (V1) | İçerik moderasyonu, duyuru |
| member | Kendi kayıtları, katılım, paylaşım, reaksiyon |
Politika özeti: `entries` yalnızca sahibi okur/yazar **veya** `entry_shares` ile bir gruba bağlıysa o grubun üyeleri **okur** (yalnızca bu bağlamda). Detay: `security-architecture.md`.

## Rate limit
Auth: Supabase yerleşik limitleri [?]; özel: `sync_push` kullanıcı başına dakikada 120 satır, `join_group` IP+kullanıcı başına 10/saat (Edge/DB sayaç).

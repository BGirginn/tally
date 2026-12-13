# Sosyal Motor (+ Başarım Motoru)

## Rekabet anahtarları (FR-S5)
`group_trackers.competition_enabled` (varsayılan **false**), üye bazlı `leaderboard_opt_out`. Sensitive tracker'larda alan **zorla false** (DB constraint).

## Güven seviyeleri ve sıralama politikası (D-015, FR-S13)
| Seviye | Kaynak | Sıralamada |
|---|---|---|
| T1 manuel | `manual` | Dahil; "manuel" rozeti; grup yöneticisi sıralamayı yalnız T2+ ile sınırlayabilir |
| T2 zamanlayıcı | `timer` (uygulama içi kronometre) | Dahil |
| T3 cihaz | `device` (HealthKit/Health Connect, V1x) | Dahil; "cihaz" rozeti |
| T4 doğrulanmış | Gelecek (kulüp yöneticisi onayı vb.) | V2 |
Ayarlar (tracker başına): `min_trust_for_ranking`. Aynı sıralamada karışık seviye **görünür**; sessiz birleştirme yok. Anomali: tek kayıtta makul üst sınırın (metrik `max`) üstü reddedilir; ani sıçrama → yönetici sinyali.

## Akış (feed)
Olay türleri: `entry_shared`, `goal_completed`, `streak_milestone`, `member_joined`, `announcement` (V1). Akış **materyalize olay** tablosu `feed_events(group_id, type, actor_id, ref_id, created_at)`; içerik görünürlüğü RLS ile üyelik + kayıt paylaşımına bağlı. Reaksiyon: `reactions(event_id, user_id, emoji)`; yorum V1x.

## Haftanın/ayın enleri
Cron dönem kapanışında kategori bazlı en iyi (toplam/istikrar/gelişim) hesaplar; yalnızca rekabet **açık** ve sensitive olmayan tracker'lar. Beraberlikte birlikte kutlanır.

## Rozet/başarım motoru (V1)
Kural veri olarak: `achievement_rules(key, scope, trigger, condition(JSON: metrik, agg, eşik, pencere), category)`. Cron + entry sonrası değerlendirme; `user_achievements(user, rule, earned_at, ref)`. **Kural DSL'i kapalı küme** (esnek kod yok). Özel başarım kategorileri: grup yöneticisi seçili şablon kurallarından seçer (serbest kural V2).

## Zararlı rekabetten kaçınma (FR-S14)
Beslenme, kilo, uyku, kalori: sıralama yok, "en çok/az" etiketi yok, streak kaybı bildirimi yok. Streak bildirimleri nazik ("seri duraklatıldı") ve kapatılabilir.

## Moderasyon
`blocks`, `reports(reason, target)`, admin kuyruğu (V1 web). Engellenen kullanıcı, engelleyenin akışında/sıralamasında görünmez (grup içi veri tutarlılığı için toplamlar etkilenmez, yalnızca görünüm).

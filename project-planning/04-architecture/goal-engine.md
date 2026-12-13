# Hedef Motoru (Goal Engine)

Takip motorundan **mantıksal olarak ayrı** (FR-G6): hedef yalnızca `rollups_daily` ve `entries`'i **okur**, kayıt yazmaz. Hedef olmadan tracker tam çalışır.

## Hedef tanımı
```
goal: id, scope(user|group), owner_user_id?, group_id?, tracker_id, metric_id?,
      aggregation(sum|avg|count_days|max|last|ratio),
      comparator(gte|lte|between|eq), target, target_max?,
      period(day|week|month|year|custom), start_date, end_date?,
      recurrence(none|repeat), contribution(per_member|pooled),
      status(active|completed|failed|archived)
```
## Eşleme (kullanıcı örnekleri → tanım)
| İhtiyaç | Tanım |
|---|---|
| Haftada 5 gün spor | scope=user, boolean metrik, aggregation=count_days, gte 5, period=week |
| Haftalık grup 100 saat ders | scope=group, duration, sum, gte 360000 sn, pooled, week |
| Günde en fazla 2 sa sosyal medya | duration, sum, lte 7200, day |
| Kiloda aralık | mass, last, between a–b (sıralama dışı, özel) |
| Tarihe kadar 10.000 sayfa | custom: start/end, sum, gte 10000 |
| Hedefsiz | kayıt yok |
| İstikrar (haftada ≥4 gün aktif) | count_days gte 4, week |

## İlerleme hesabı
`progress = f(rollups[period window])`. Hesap **okuma zamanında** (SQL fonksiyonu `goal_progress(goal_id, as_of)`) yapılır; performans için `goal_progress_cache` cron ile yenilenir. Dönem sınırı: grup hedefinde grubun saat dilimi, bireyselde kullanıcının; hafta başı Pazartesi (ayarlanabilir).
- `lte` hedeflerde "başarısız" yalnızca dönem **bitince** işaretlenir.
- Eksik veri ≠ 0: `count_days` hedefinde kayıt yok = o gün yok; `sum` için 0 kabul edilir ama "veri yok" ayrımı UI'da korunur.

## Grup hedefi katkısı
`contribution=pooled`: tüm katılımcı üyelerin paylaşılmış kayıtları toplanır; katkı dağılımı (üye payı) gösterilir. Üye gruptan çıkınca (D-014) seçime göre katkı kalır/kalkar.

## Yaşam döngüsü
Oluştur → aktif → dönem sonu cron: tamamla/başarısız → `repeat` ise yeni dönem. Bildirimler: %50, %100, yaklaşan bitiş (kullanıcı tercihi).

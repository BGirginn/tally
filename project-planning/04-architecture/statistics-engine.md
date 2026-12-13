# İstatistik Motoru

## Strateji: günlük rollup + SQL
Ham veri `entries`/`entry_values`; okuma yükünü **`rollups_daily`** taşır.
```
rollups_daily(user_id, tracker_id, metric_id, local_date,
              sum, cnt, min, max, last_value, last_at, updated_at,
              PK(user_id, tracker_id, metric_id, local_date))
```
Güncelleme: entry insert/update/delete trigger'ı ilgili (user,tracker,metric,gün) satırını **yeniden hesaplar** (artımlı toplama değil: düzenleme/silme güvenliği için o günün tüm kayıtlarından türetilir; gün başına satır azdır).

## Grup görünümü
Grup toplamları = Σ rollups, **yalnızca** `entry_shares` ile o grubun tracker'ına yansıtılmış kayıtlar. Bunun için `group_rollups_daily(group_tracker_id, user_id, metric_id, local_date, …)` (paylaşım değişince yeniden hesaplanır). Böylece sorgular çok kullanıcılı birleşim yapmaz.

## İstatistik kataloğu
| İstatistik | Hesap | Notlar |
|---|---|---|
| Toplam/ort./min/maks/son | rollup'lardan | `aggs_allowed`'a uyar |
| Aktif gün sayısı | `count(distinct local_date)` | |
| Streak | Ardışık aktif gün; dönem: kullanıcı tz | Hedefsiz tracker'da "kayıt var" günü; "kurtarma günü" V1x hipotezi |
| Değişim oranı | (bu dönem − önceki) / önceki | önceki=0 ise "yeni" etiketi |
| Kişisel rekor | maks. dönem/oturum | tip bazlı |
| Heatmap | gün bazlı değer | |
| Haftalık/aylık rapor | cron → özet JSON → push + ekran | V1 |

## Zaman dilimi, birim, düzenleme
- Gün sınırı: kayıt anındaki `tz` ile `local_date`; grup sıralamasında dönem sınırı grup tz'sine göre **`occurred_at`'tan yeniden türetilir** (grup dönem tablosu) — tutarsızlık riskini önlemek için `group_rollups` grup tz'sinde hesaplanır.
- Birim: depolama kanonik; görüntü dönüşümü istemcide; kullanıcı birim tercihini değiştirirse veri değişmez.
- Eksik veri: `NULL`≠0; grafiklerde boşluk.
- Düzenlenen kayıt: `edited_at` ve sıralamada "düzenlendi" bayrağı (kötüye kullanımda moderasyon sinyali).

## Sıralama kriterleri
total, average, goal_completion_pct, frequency (aktif gün), consistency (haftalık hedef karşılama oranı / hafta sayısı), improvement (önceki aynı uzunluktaki döneme göre %), personal_record. Hepsi SQL fonksiyonu `get_leaderboard()`; sonuçlar kısa TTL ile önbelleğe alınabilir.

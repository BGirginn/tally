# Evrensel Takip Motoru (Universal Tracking Engine)

## Tasarım: "kontrollü esneklik"
Serbest no-code yok. Kullanıcı **sabit tip kataloğundan** metrik seçer; her tipin birimi, doğrulaması, giriş bileşeni ve izinli toplama yöntemleri **kodda tanımlıdır**.

## Metrik tip kataloğu
| Tip | Kanonik depolama | Birimler (görüntü) | Giriş | İzinli toplama | Not |
|---|---|---|---|---|---|
| number | numeric | serbest etiket | adımlayıcı | sum, avg, min, max, last | ör. çözülen soru |
| counter | integer (+1 olay) | adet | tek dokunuş | sum, count_days | |
| duration | saniye | dk, sa | kronometre/alan | sum, avg, min, max | |
| distance | metre | km, mi | alan | sum, avg, max | |
| mass | gram | kg, lb | alan | avg, min, max, last, **sum yok** | vücut ağırlığı toplanamaz |
| energy | kcal | kcal, kJ | alan | sum, avg | hassas sınıf |
| boolean | bool | — | anahtar | count_days, ratio | tamamlama |
| category | metin (enum) | — | seçim | count_by, mode | koşu türü |
| text | metin | — | alan | none | not |
| datetime | timestamptz | — | seçici | min, max, last | |
| checklist (V1) | JSON dizi | — | liste | ratio | |
| derived (V1) | hesaplanır | — | yok | türe bağlı | sabit formüller: pace = süre/mesafe, hız = mesafe/süre, oran |
| external (V1x) | kaynak etiketli numeric | — | yok | tipe göre | `source` ≠ manual |

## Metrik tanımı alanları
`id, tracker_id, key, label, type, unit_display, agg_default, aggs_allowed[], groupable (grup toplamında kullanılabilir mi), min, max, required, sensitive (sıralamaya girmez), position, config(JSONB: seçenekler, adım, ön ayarlar)`.

## Kayıt (entry) kuralları
- Bir **entry** = bir tracker için bir olay/oturum (ör. "Pazartesi 14:00 koşusu"); 1..N **entry_values** (metrik başına bir satır).
- `occurred_at (timestamptz)`, `tz`, `local_date` yazma anında sabitlenir (sonradan saat dilimi değişse de gün kayması olmaz).
- `source ∈ {manual, timer, import_csv, device, external}`, `trust_level` buna göre atanır.
- Doğrulama iki katmanlı: Dart (UX) + DB `CHECK` / trigger (güvenlik). `value_num` ≥ 0 (tüm tipler), metrik `max` aşımı reddedilir.
- Düzenleme: `version++`, `updated_at`; rollup yeniden hesaplanır. Silme: `deleted_at`.

## Şablonlar
`tracker_templates` (sistem sahipli, sürümlü). Şablondan tracker oluşturunca **kopyalanır** (kullanıcı değişikliği şablonu etkilemez). MVP şablonları: Ders çalışma, Soru çözme, Koşu, Spor (set/tekrar/ağırlık V1), Kitap okuma, Dil çalışma, Su, Alışkanlık (evet/hayır).

## Reddedilen alternatifler
Serbest formül/ifade motoru (kontrol edilemez, test edilemez), kullanıcı tanımlı SQL/script. Gerekçe: D-004.

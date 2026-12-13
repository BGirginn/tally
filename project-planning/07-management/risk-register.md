# Risk Kaydı

Olasılık/Etki: D(üşük) O(rta) Y(üksek).
| ID | Risk | O | E | Azaltma | Sahip | Durum |
|---|---|---|---|---|---|---|
| R-01 | Kapsam şişmesi, MVP gecikir | Y | Y | `mvp-scope` kilidi; değişiklik = karar günlüğü girdisi | Geliştirici | Açık |
| R-02 | Değer önerisi tutunmaz (rakipler yeterli) [D: doğrudan rakip var] | O | Y | Discovery + 3 pilot; durdurma kriterleri | | Açık |
| R-03 | RLS hatası → gruplar arası sızıntı | D | Y | Permission test paketi, çift gözden geçirme | | Açık |
| R-04 | Strava/Garmin/Google/Apple politika değişimi | Y | O | Entegrasyonlar çekirdeğin dışında; adapter; üç aylık politika taraması | | Açık |
| R-05 | KVKK/GDPR uyumsuzluğu (sağlık, yurt dışı aktarım) | O | Y | Avukat incelemesi, minimizasyon, MVP'de sağlık entegrasyonu yok | | Açık |
| R-06 | Apple 5.1.3 yorumu: sağlık verisi grup paylaşımı reddedilir | O | O | V1x öncesi Apple'a ön soru; fallback: yalnızca kişisel görünüm | | Açık |
| R-07 | Sync çakışması / veri kaybı | O | Y | Idempotent upsert, tombstone, gerçek cihaz testleri | | Açık |
| R-08 | Tek geliştirici bağımlılığı / tükenme | Y | Y | Küçük iş paketleri, AI ajanlar, aşama geçit kontrolleri | | Açık |
| R-09 | 18 yaş altı kullanıcılar (öğrenci segmenti) için yasal/mağaza kuralları | O | Y | Q-05 avukat; yaş kapısı/ebeveyn onayı tasarımı | | Açık |
| R-10 | Hile/uydurma veriyle sıralama bozulur | O | O | Güven seviyeleri, rekabet varsayılan kapalı, rapor | | Açık |
| R-11 | Altyapı maliyeti sapması (egress/MAU) | D | O | Delta sync, izleme, bütçe uyarıları | | Açık |
| R-12 | UGC moderasyon yükü | O | O | Özel gruplar önce, engelle/şikâyet, V2'ye kadar açık topluluk yok | | Açık |
| R-13 | Supabase bağımlılığı/kesinti | D | O | Standart PG, yedek, çıkış planı | | Açık |
| R-14 | Düşük ödeme dönüşümü (özellikle TR) | Y | O | Maliyeti düşük tut, grup premium testi | | Açık |
| R-15 | iOS arka plan kısıtları (kronometre, sync, bildirim) | O | O | Yerel zamanlayıcı (başlangıç zamanı saklanır, sayaç değil) | | Açık |

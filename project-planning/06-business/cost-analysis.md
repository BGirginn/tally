# Maliyet Analizi (Altyapı) — Tahmin

**Güvenilirlik:** Supabase birim fiyatları **[D]** (2026-12-09'da erişilen sayfa ve ikincil analizler). Büyük işlem (compute) katmanı fiyatları ve diğer servisler **[?]**; sonuçlar **[T]** aralıklardır. Kullanım varsayımları aşağıda açık.

## Doğrulanmış fiyat girdileri [D]
Pro: $25/ay (1 proje) · 100K MAU dahil, sonrası $0,00325/MAU · 8 GB disk dahil, sonrası $0,125/GB · 250 GB egress dahil, sonrası $0,09/GB · 100 GB dosya depolama, sonrası $0,0213/GB · günlük yedek 7 gün · PITR (7 gün) ≈$100/ay (ikincil) · $10 compute kredisi (Micro). Free: 50K MAU, 500 MB DB, 5 GB egress, 1 GB depolama; 1 hafta hareketsizlikte duraklar.

## Kullanım varsayımları [T]
| Parametre | Düşük | Orta | Yüksek |
|---|---|---|---|
| Aylık aktif / kayıtlı | %25 | %35 | %50 |
| Kayıt/aktif kullanıcı/gün | 1,5 | 3 | 6 |
| Satır büyüklüğü (indeksle) | ~1 KB | ~1 KB | ~1,5 KB |
| Egress / MAU / ay | 15 MB | 30 MB | 60 MB |
| Push/MAU/ay | 10 | 30 | 60 |

## Senaryo tablosu (USD/ay) — Orta senaryo (aralık: düşük–yüksek)
Formüller: DB yıllık büyüme = MAU × kayıt/gün × 365 × satır; egress = MAU × MB.
| Kayıtlı | MAU (orta) | DB 1. yıl | Egress/ay | Supabase (plan + compute + overage) | Push/izleme/diğer | **Toplam aralık** |
|---|---|---|---|---|---|---|
| 100 | 35 | ~40 MB | ~1 GB | Free veya Pro $25 | ~$0 | **$0 – 25** |
| 1.000 | 350 | ~0,4 GB | ~10 GB | Pro $25 (+Micro, kredi karşılar) | ~$0–10 | **$25 – 40** |
| 10.000 | 3.500 | ~4 GB | ~105 GB | Pro $25 + Small ≈$5 net | ~$10–50 (izleme/analitik) | **$40 – 120** |
| 100.000 | 35.000 | ~40 GB | ~1 TB | Pro $25 + Medium/Large [?]$50–100 + disk ≈$4 + egress ≈$68 | ~$50–300 | **$200 – 600** |
| 1.000.000 | 350.000 | ~400 GB | ~10 TB | MAU aşımı ≈$810 + egress ≈$880 + XL/2XL [?]$200–400 + disk ≈$50 + replika/PITR ≈$300 | ~$500–3.000 | **$2.500 – 7.000+** (mimari yeniden değerlendirilir) |
**Notlar:** (1) 1M kayıtlı ölçekte egress ve compute baskındır; CDN/önbellek, delta sync ve sıkıştırma ile düşürülebilir [Ç]. (2) Düşük/yüksek senaryolar tabloda yaklaşık ×0,5 / ×2,2 çarpanıdır; kesin değil. (3) Bildirim: FCM/APNs bildirim başına ücret yok [?]. (4) Entegrasyon API ücretleri (Strava aboneliği, Garmin lisans) hariç — V2 kararı.

## Sabit giderler [?]
Apple Developer (yıllık) + Google Play (bir kerelik) hesap ücretleri, alan adı, avukat danışmanlığı (**teklif alınacak**, tutar bilinmiyor), tasarım varlıkları. Mağaza komisyonları gelirden düşer.

## Kaynak (insan) planlaması
| Senaryo | Ekip | V1.0'a süre [T] | Not |
|---|---|---|---|
| **Tek geliştirici + AI ajanları** | 1 | 7–9 ay | Tasarımcı yok → UI sistemi sade tutulur; hukuki/güvenlik dış danışman |
| **Küçük ekip** | 1 mobil + 1 backend/DB + 0,5 tasarım + 0,25 PM/QA | 4–5 ay | Entegrasyonlar paralel; maliyet = maaşlar (bilinmiyor) |

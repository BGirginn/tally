# Ürün Gereksinimleri

**Etiket:** **[K]** kullanıcının belirttiği kesin gereksinim · **[Ö]** Claude önerisi · **[H]** doğrulanacak hipotez.
Öncelik: MoSCoW → M/S/C/W. Aşama: MVP / B (Beta) / V1 / V1x / V2.

## Evrensel Takip Motoru
| ID | Gereksinim | Tür | Öncelik | Aşama |
|---|---|---|---|---|
| FR-T1 | Kullanıcı kendi takip listesini (tracker) oluşturur; bir tracker birden çok metrik içerir | K | M | MVP |
| FR-T2 | Hazır şablonlar (ders, koşu, spor, okuma, dil, su) ve şablonu özelleştirme | K | M | MVP |
| FR-T3 | Metrik tipleri: number, duration, distance, mass, energy, boolean, counter, category, text, datetime | K | M | MVP |
| FR-T4 | Checklist, kronometre, tekrarlı kayıt | K | S | MVP (kronometre, tekrarlı) / V1 (checklist) |
| FR-T5 | Türetilmiş metrik (ör. tempo = süre/mesafe) — **sabit formül kümesi**, serbest formül yok | K/Ö | S | V1 |
| FR-T6 | Metrik başına birim, doğrulama (min/max), varsayılan toplama (sum/avg/min/max/last/count_days/none) | K | M | MVP |
| FR-T7 | Toplanamaz metriğin (ör. vücut ağırlığı) grup toplamında kullanılması engellenir | K | M | MVP |
| FR-T8 | Harici kaynaktan alınan değer (kaynak etiketiyle) | K | S | V1x |

## Hedef Sistemi
| ID | Gereksinim | Tür | Öncelik | Aşama |
|---|---|---|---|---|
| FR-G1 | Hedefsiz takip (varsayılan) | K | M | MVP |
| FR-G2 | Bireysel hedef: ≥, ≤, aralık, =; gün/hafta/ay/yıl/özel tarih | K | M | MVP |
| FR-G3 | Ortak grup hedefi (üyelerin katkısı toplanır) | K | M | MVP |
| FR-G4 | İstikrar hedefi (haftada N gün) | K | S | MVP |
| FR-G5 | Tekrarlayan hedef (otomatik yeni dönem) | K | S | V1 |
| FR-G6 | Hedef motoru takip motorundan mantıksal olarak ayrı; ilerleme **hesaplanır** | K | M | MVP |

## Grup & Sosyal
| ID | Gereksinim | Tür | Öncelik | Aşama |
|---|---|---|---|---|
| FR-S1 | Özel grup, davet bağlantısı, roller (owner/admin/member) | K | M | MVP |
| FR-S2 | Moderatör rolü, duyurular, kurallar | K | S | V1 |
| FR-S3 | Üyenin hangi tracker'lara katılacağını seçmesi | K | M | MVP |
| FR-S4 | Aynı kaydı birden çok gruba yansıtma, kullanıcı kontrolünde | K | M | MVP |
| FR-S5 | Liderlik tabloları (toplam, ort., hedef %, sıklık, istikrar, gelişim, rekor) — tracker bazında aç/kapa | K | M (toplam/sıklık/istikrar) / S (diğerleri) | MVP/V1 |
| FR-S6 | Streak, kişisel rekor | K | M | MVP |
| FR-S7 | Rozet/başarım (kural tabanlı) | K | S | V1 |
| FR-S8 | Reaksiyon | K | S | B |
| FR-S9 | Yorum, challenge, paylaşılabilir kart | K | C | V1x |
| FR-S10 | Haftalık/aylık özet (push + ekran) | K | S | V1 |
| FR-S11 | Herkese açık topluluk + keşfet | K | W (MVP) | V2 |
| FR-S12 | Kurumsal/organizasyon grupları | K | W | V2 |
| FR-S13 | Doğrulanmış vs manuel veri sıralama politikası (D-015) | K | M | MVP |
| FR-S14 | Hassas alanlarda zararlı rekabetten kaçınma (D-010) | K | M | MVP |

## Etkinlik
| ID | Gereksinim | Tür | Öncelik | Aşama |
|---|---|---|---|---|
| FR-E1 | Etkinlik oluştur, RSVP, hatırlatma | K | C | V1x |
| FR-E2 | Tekrarlı etkinlik, takvim entegrasyonu, etkinlik sonrası kayıt | K | C/W | V2 |

## Veri girişi, istatistik, entegrasyon
| ID | Gereksinim | Tür | Öncelik | Aşama |
|---|---|---|---|---|
| FR-D1 | Tek dokunuş, hızlı kayıt, geriye dönük, kronometre | K | M | MVP |
| FR-D2 | Çevrimdışı kayıt + sonradan senkron | K | M | MVP |
| FR-D3 | CSV içe aktarma | K | C | V1x |
| FR-D4 | Kendi GPS kayıt motoru | K | W | V2 değerlendirme |
| FR-A1 | Gün/hafta/ay/yıl/özel aralık, ortalama, dönem karşılaştırma, heatmap | K | M (gün-hafta-ay, heatmap) / S (diğer) | MVP/V1 |
| FR-A2 | Zaman dilimi, birim dönüşümü, eksik veri ≠ sıfır, düzenlenen kayıt | K | M | MVP |
| FR-I1 | HealthKit / Health Connect (kullanıcının **kendi** cihaz verisi, izinle) | K | S | V1x |
| FR-I2 | Strava, Garmin, Fitbit→Google Health, Samsung Health, GitHub, takvimler, besin DB | K | C/W | V2 (her biri ayrı doğrulama) |

## Fonksiyonel olmayan gereksinimler
| ID | Gereksinim |
|---|---|
| NFR-1 | Kayıt ekleme p95 < 300 ms (yerel), senkron arka planda |
| NFR-2 | Çevrimdışı: tüm kayıt/okuma temel akışları internetsiz çalışır |
| NFR-3 | Gruplar arası veri sızıntısı = 0 (otomatik permission test paketi, release engelleyici) |
| NFR-4 | Hesap silme ve veri dışa aktarma uygulama içinden |
| NFR-5 | Erişilebilirlik: dinamik yazı boyutu, kontrast AA, ekran okuyucu etiketleri |
| NFR-6 | Yerelleştirme: TR + EN (ilk gün), RTL kapsam dışı |
| NFR-7 | Kaza durumunda veri kaybı yok: günlük yedek (doğrulandı: Supabase Pro 7 gün) + PITR opsiyonel |

## Eleştirel notlar (kullanıcı fikirlerine itirazlar)
1. **"Evrensellik" riski [Ç]:** Genel amaçlı araçlar boş-sayfa sorunu yaratır. Çözüm: şablon-öncelikli onboarding; MVP'de 8 iyi şablon.
2. **Strava liderlik tablosu [D]:** API sözleşmesi ile uyumsuz (bkz. `integration-research.md`).
3. **Manuel veriyle liderlik tablosu [Ç]:** Hile ve baskı yaratır → güven seviyeleri (D-015) ve varsayılan kapalı rekabet.
4. **Kapsam [Ç]:** Etkinlik + challenge + rozet + herkese açık topluluk + entegrasyonlar tek geliştirici için MVP'yi imkânsız kılar → aşamalı.
5. **Sağlık verisi [D]:** KVKK'da özel nitelikli veri; beslenme/kilo/uyku tracker'ları varsayılan özel.

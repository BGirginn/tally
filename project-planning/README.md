# Tally (geçici kod adı) — Proje Planlama Dokümantasyonu

> **Tarihsel Arşiv Notu (2026-12-12):** Bu klasör `2026-12-09` tarihli ilk araştırma, ürün vizyonu, gereksinimler ve mimari planlama arşividir (`KD-13` gereği orijinal metni korunur). Güncel kod durumu (`app/`, `supabase/`), karar değişiklikleri (`KD-01`–`KD-15`) ve kalan tüm işler için [`../README.md`](../README.md), [`../project-production/README.md`](../project-production/README.md) ve [`../project-production/release/missing-items-checklist.md`](../project-production/release/missing-items-checklist.md) belgelerini kullanın.

> Durum: **Planlama v0.1** · Tarih: 2026-12-09 · Kod yazılmadı (bu aşama yalnızca araştırma, tasarım, mimari ve plan).
> Dil: Türkçe. Teknik terimler İngilizce bırakıldı.

## Ürün tek cümlede
Kişisel ve grup bazlı, kullanıcı tanımlı ölçümlerle (süre, mesafe, sayaç, evet/hayır…) çalışan; hedefin **isteğe bağlı** olduğu, her grubun kendi takip listelerini kurduğu mobil takip platformu (iOS + Android).

## Bu çalışmanın en önemli 6 bulgusu
1. **Strava ile sosyal liderlik tablosu yapılamaz.** 2026 API Sözleşmesi, bir kullanıcının Strava verisini yalnızca o kullanıcıya göstermeye izin veriyor; başka üyelere gösterim yasak. → Strava, sosyal yüzeylerin dışında tutuldu (D-007).
2. **Doğrudan rakipler var** (HabitFriend, Goalify, Habit Huddle, DayTrace vb.). Özel birim, esnek hedef, grup ve liderlik tablosu onlarda da mevcut. "Benzersiz" iddiası **doğrulanmadı**; fark hipotez olarak tanımlandı (`01-product/product-vision.md`).
3. **Fitbit Web API kapatıldı/kapatılıyor** (Google Health API'ye geçiş, tüm scope'lar "Restricted" ve güvenlik incelemesi gerektiriyor). Garmin API yalnızca onaylı işletmelere açık; başvurular 21 Ekim 2026'da yeniden açılmış.
4. **MVP'de harici entegrasyon yok.** İlk entegrasyon cihaz içi sağlık depoları (HealthKit / Health Connect), V1.x'te.
5. **Teknoloji:** Flutter + Supabase (PostgreSQL, EU bölgesi) + Drift (yerel SQLite) — gerekçeli seçim `04-architecture/technology-selection.md`.
6. **Veri modeli:** ilişkisel çekirdek + tipli değer tablosu + günlük rollup; saf JSONB/EAV reddedildi (`04-architecture/database-design.md`).

## Doküman haritası
| Klasör | İçerik |
|---|---|
| `01-product/` | Vizyon, gereksinimler (kesin / öneri / hipotez ayrımıyla), özellik envanteri, persona, kullanım senaryoları |
| `02-research/` | Pazar, rakipler, entegrasyonlar, yasal gereksinimler, **sources.md** (bağlantı + erişim tarihi) |
| `03-design/` | Bilgi mimarisi, akışlar, 22 ekran envanteri, UX ilkeleri |
| `04-architecture/` | Sistem, teknoloji seçimi, motorlar (tracking/goal/statistics/social), entegrasyon, DB, API, güvenlik |
| `05-development/` | MVP kapsamı, yol haritası, backlog (epic→task), test, yayın |
| `06-business/` | Gelir modeli, maliyet, fiyat hipotezi, büyüme |
| `07-management/` | Risk kaydı, karar günlüğü, varsayımlar, açık sorular |

## Okuma sırası (yeni geliştirici / AI ajan için)
`README` → `01-product/product-vision` → `01-product/product-requirements` → `05-development/mvp-scope` → `04-architecture/system-architecture` → `04-architecture/database-design` → `05-development/product-backlog` → `07-management/decision-log` + `assumptions`.

## Bilgi güvenilirlik etiketleri (tüm dokümanlarda)
- **[D] Doğrulandı** — bu oturumda resmî/birincil ya da açıkça belirtilen ikincil kaynaktan okundu, `sources.md`'de kayıtlı.
- **[Ç] Çıkarım** — doğrulanmış gerçeklerden mantıksal sonuç.
- **[T] Tahmin** — varsayıma dayalı sayı; kullanılan varsayım belirtilir.
- **[?] Doğrulanmadı** — eğitim bilgisinden; karar vermeden önce doğrulanmalı.

## Güncel proje durumu
| Alan | Durum |
|---|---|
| Ürün adı | Geçici: Tally |
| Teknoloji | Önerildi (Flutter + Supabase), onay bekliyor |
| Bütçe / ekip | Varsayım: tek geliştirici + AI kod ajanları (`assumptions.md`) |
| Sonraki adım | `open-questions.md` Q-01…Q-06 yanıtları → Product Discovery (10–15 kullanıcı görüşmesi) → PoC |

## Bilinen eksikler (bu sürümde)
Rakiplerin çoğu (Strava, MyFitnessPal, Habitica, Habitify, Streaks, Forest, Study Together, Notion, Hevy…) ve Samsung Health / GitHub / besin veritabanı entegrasyonları **bu oturumda araştırılmadı**; `[?]` ile işaretli ve `open-questions.md`'de görev olarak listeli. GDPR, Apple/Google UGC politikaları ve mağaza komisyonları da doğrulanmadı.

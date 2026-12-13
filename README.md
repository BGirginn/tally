# Tally (geçici kod adı) — Proje Dokümantasyonu ve Üretim Merkezi

> Durum: **Aktif Üretim Geliştirme (M1–M11 yerel çekirdek tamamlandı · Yayın durumu: KAPALI)** · Tarih: **2026-12-12**.
> Dil: Türkçe. Teknik terimler İngilizce bırakıldı. ([Ajan çalışma rehberi](AGENTS.md) · [Canlı eksik listesi](project-production/release/missing-items-checklist.md))

## Ürün tek cümlede
Kişisel ve grup bazlı, kullanıcı tanımlı ölçümlerle (süre, mesafe, sayaç, evet/hayır…) çalışan; hedefin **isteğe bağlı** olduğu, her grubun kendi takip listelerini kurduğu mobil takip platformu (iOS + Android).

## Bu çalışmanın en önemli 6 bulgusu
1. **Strava ile sosyal liderlik tablosu yapılamaz.** 2026 API Sözleşmesi, bir kullanıcının Strava verisini yalnızca o kullanıcıya göstermeye izin veriyor; başka üyelere gösterim yasak. → Strava, sosyal yüzeylerin dışında tutuldu (D-007).
2. **Doğrudan rakipler var** (HabitFriend, Goalify, Habit Huddle, DayTrace vb.). Özel birim, esnek hedef, grup ve liderlik tablosu onlarda da mevcut. "Benzersiz" iddiası **doğrulanmadı**; fark hipotez olarak tanımlandı (`01-product/product-vision.md`).
3. **Fitbit Web API kapatıldı/kapatılıyor** (Google Health API'ye geçiş, tüm scope'lar "Restricted" ve güvenlik incelemesi gerektiriyor). Garmin API yalnızca onaylı işletmelere açık; başvurular 21 Ekim 2026'da yeniden açılmış.
4. **MVP'de harici entegrasyon yok.** İlk entegrasyon cihaz içi sağlık depoları (HealthKit / Health Connect), V1.x'te.
5. **Teknoloji:** Flutter + Supabase (PostgreSQL, EU bölgesi) + Drift (yerel SQLite) — gerekçeli seçim `04-architecture/technology-selection.md`.
6. **Veri modeli:** ilişkisel çekirdek + tipli değer tablosu + günlük rollup; saf JSONB/EAV reddedildi (`04-architecture/database-design.md`).

## Doküman ve kod haritası
| Klasör | İçerik |
|---|---|
| `app/` | Flutter uygulaması (Drift v3 şifreli SQLite + Riverpod + Supabase adaptörleri; [`app/README.md`](app/README.md)) |
| `supabase/` | PostgreSQL 17 SQL migrasyonları (`22` dosya), pgTAP yetki/sızıntı testleri ve `verify-database.sh` |
| `project-production/` | Üretim uygulama tasarımı, [canlı eksik listesi (A/B/C)](project-production/release/missing-items-checklist.md), [üretim hazırlığı](project-production/production-readiness.md), [izlenebilirlik](project-production/requirement-traceability.md), [tasarım sistemi](project-production/design/design-system.md), [uyum](project-production/compliance/) ve [geçitler](project-production/release/release-gates.md) |
| `project-planning/` | Tarihsel ilk planlama arşivi (`01-product/` … `07-management/`, [`project-planning/README.md`](project-planning/README.md)) |

Üretim uygulama dokümanları [`project-production/`](project-production/), uygulama kodu [`app/`](app/), veritabanı şeması [`supabase/`](supabase/) ve tarihsel ilk planlama [`project-planning/`](project-planning/) altında bulunur.

## Okuma sırası (yeni geliştirici / AI ajan için)
[`AGENTS.md`](AGENTS.md) → [`missing-items-checklist.md`](project-production/release/missing-items-checklist.md) → [`production-readiness.md`](project-production/production-readiness.md) → [`requirement-traceability.md`](project-production/requirement-traceability.md) → [`audit-and-decisions.md`](project-production/audit-and-decisions.md) → [`project-production/implementation/`](project-production/implementation/) → tarihsel ürün kapsamı için [`project-planning/README.md`](project-planning/README.md).

## Bilgi güvenilirlik etiketleri (tüm dokümanlarda)
- **[D] Doğrulandı** — bu oturumda resmî/birincil ya da açıkça belirtilen ikincil kaynaktan okundu, `sources.md`'de kayıtlı.
- **[Ç] Çıkarım** — doğrulanmış gerçeklerden mantıksal sonuç.
- **[T] Tahmin** — varsayıma dayalı sayı; kullanılan varsayım belirtilir.
- **[?] Doğrulanmadı** — eğitim bilgisinden; karar vermeden önce doğrulanmalı.

## Güncel proje durumu (2026-12-12)
| Alan | Durum |
|---|---|
| Ürün adı | Geçici: Tally (karar `Q-06` açık) |
| Teknoloji ve kod | Flutter 3.50.2 / Dart 3.14.2 + Drift v3 + Riverpod + Supabase adaptörleri (**M1–M11 tamamlandı; `94/94` Flutter testi yeşil, `0` analyzer hatası**) |
| Veritabanı & Docker | `22` SQL migration hazır (`supabase/migrations/`). İlk 18 migration Docker/PG 17.12’de 321 pgTAP kontrolünden geçti; son 4 migration + yeni RPC’ler `GAP-B01` kapsamında Docker’da doğrulanacak |
| Yayın ve kalan eksikler | **Yayın kapalı.** Kalan tüm A (kod içi/UI/Edge), B (native/yerel Docker) ve C (bulut/cihaz/hukuk/mağaza) işleri [canlı eksik listesinde](project-production/release/missing-items-checklist.md) takip edilir |

## Bilinen açık kararlar ve dış araştırmalar
Rakiplerin bir kısmı (`Forest`, `Study Together`, `Strava Clubs`, `Habitica`, `Hevy`, `MyFitnessPal`) ve `Samsung Health` / `GitHub` / besin veritabanı entegrasyonları V2 adayları olarak `project-planning/07-management/open-questions.md` (`Q-09`–`Q-12`) ve `GAP-C07` kapsamında ertelenmiştir. Hukuk/yaş/KVKK-GDPR (`Q-05`), bütçe/ekip (`Q-01`–`Q-02`), hedef ülke (`Q-04`) ve marka (`Q-06`) kararları ürün sahibi/avukat onayı beklemektedir (`GAP-C05`).

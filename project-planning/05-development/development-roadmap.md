# Geliştirme Yol Haritası

İş yükü = tek geliştirici + AI ajanlar, kişi-hafta (kh) **[T]**. Nakit maliyet kolonu yalnızca doğrudan giderler (geliştirici emeği hariç); sayılar `cost-analysis.md` ile uyumludur.

| Aşama | Amaç | Kapsam | Süre (kh) | Nakit maliyet [T] | Tamamlanma kriteri |
|---|---|---|---|---|---|
| **0 Product Discovery** | H1–H4'ü emek harcamadan sına | 15 görüşme, rakip derinleştirme, Figma tıklanabilir prototip, Q-01…Q-06 | 3 | ~0 | ≥10 görüşmeden ≥6'sı "gruba davet ederim"; segment A/B netleşti |
| **1 Proof of Concept** | Teknik riskleri kapat | Tracking + sync + RLS çekirdeği, 2 kullanıcı, 2 grup, çoklu-grup paylaşım, 1 şablon | 3 | Supabase Free | Offline→sync idempotent; RLS sızıntı testi geçer; kayıt <300 ms |
| **2 MVP** | Değer önerisini ölçülebilir kılmak | `mvp-scope.md` | 12 | Supabase Pro ~$25/ay + hesaplar | MVP kabul kriterleri |
| **3 Internal Alpha** | Hata ve kullanılabilirlik | 5–10 tanıdık, TestFlight/Internal Testing | 2 | — | Crash-free ≥99%, kritik hata 0 |
| **4 Closed Beta** | Retention | 3 pilot grup (≈30–60 kişi), haftalık geri bildirim, reaksiyon | 6 (≈%50 geliştirme) | ~Pro | 4. hafta grup retention ≥%50; NPS/öneri soruları |
| **5 Public Beta** | Ölçek ve mağaza | Açık TestFlight/Play open testing, ASO, Sentry izleme, gizlilik/mağaza metinleri | 4 | — | Mağaza onaylı; p95 hatalar kabul |
| **6 V1.0** | Genel yayın | Hedef türleri tam, haftalık/aylık özet, rozet, moderasyon paneli, moderatör rolü, yıl/özel aralık istatistik | 6 | ~Pro + küçük | Yayın kontrol listesi; permission + güvenlik gözden geçirme |
| **7 V1.x** | Büyüme ve entegrasyon | HealthKit/Health Connect, etkinlik+RSVP, yorum, challenge, kart, CSV | 12 | Pro+ | İlk entegrasyon izin süreçleri tamam |
| **8 V2.0** | Genişleme | Garmin/Google Health başvuruları, takvim, herkese açık topluluk + moderasyon, kendi GPS değerlendirmesi, kurumsal | 16+ | Değişken | Ayrı iş planı |
| **9 Uzun vade** | | Web/masaüstü, API, kulüp paketleri | — | — | — |

**Toplam V1.0'a:** ≈ 31 kh geliştirme emeği; takvimde ≈ 36 hafta (~8–9 ay, Beta dönemlerinde geliştirme %50) **[T]**.

## Kritik yol
Şema/RLS → Sync çekirdeği → Kayıt + paylaşım → Grup toplamı/sıralama → Pilot → Mağaza.
```mermaid
gantt
  dateFormat  YYYY-MM-DD
  title Hedef takvim (başlangıç varsayımsal)
  section Keşif
  Discovery           :a1, 2027-01-04, 3w
  PoC                 :a2, after a1, 3w
  section Yapım
  MVP                 :a3, after a2, 12w
  Internal Alpha      :a4, after a3, 2w
  section Pilot
  Closed Beta         :a5, after a4, 6w
  Public Beta         :a6, after a5, 4w
  section Yayın
  V1.0                :a7, after a6, 6w
```
## Aşama geçit kuralları
Her aşamadan sonra **dur/devam/döndür** kararı (`decision-log.md`'ye yazılır). Discovery veya Beta kriterleri sağlanmazsa kapsam yeniden değerlendirilir; "devam" varsayılan değildir.

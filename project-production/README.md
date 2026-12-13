# Tally üretim planı

**2026-12-12 · Aktif Üretim Geliştirme (M1–M11 yerel çekirdek tamamlandı · Yayın durumu: kapalı).** Ürün kapsamını [mevcut plan](../project-planning/README.md) belirler. Bu paket üretim uygulaması, doğrulama kanıtı ve operasyon geçitlerinin merkezidir.

| İhtiyaç | Başlangıç belgesi |
|---|---|
| Bugün yapılacak hangi A/B/C eksikleri var? | [Canlı eksik listesi (A / B / C)](release/missing-items-checklist.md) |
| 42 iş paketinin durumu ve kanıtları | [Üretim hazırlığı ve 42 iş paketi](production-readiness.md) · [Uygulama backlog’u](release/delivery-backlog.md) |
| Şimdiki kod neyi karşılıyor? | [İzlenebilirlik](requirement-traceability.md) · [Denetim ve kararlar](audit-and-decisions.md) |
| Flutter, DB, göç, sync, API ve domain | [Implementation](implementation/) · [OpenAPI 3.1](implementation/openapi.json) |
| Tasarım sistemi ve ekranlar | [Tasarım sistemi](design/design-system.md) · [22 ekranın sözleşmesi](design/screen-specifications.md) |
| Ortam, CI/CD, imza, hesap ve maliyet | [Altyapı](infrastructure/environments-delivery.md) |
| Sürekli izleme, analitik, moderasyon, backup ve incident | [Runbook](operations/operations-runbook.md) · [Olay kayıt defteri](operations/analytics-event-registry.md) |
| KVKK/GDPR/mağaza/sağlayıcı politikaları | [Resmî kaynaklar](compliance/kaynak-ve-yayin-kosullari.md) · [Saklama ve izinler](compliance/veri-yasami-ve-kaynak-izinleri.md) |
| Kullanıcı metinleri | [Gizlilik ve aydınlatma taslağı](compliance/gizlilik-ve-aydinlatma-taslagi.md) · [Kullanım koşulları taslağı](compliance/kullanim-kosullari-taslagi.md) |
| Alpha, beta ve production | [Aşama geçitleri ve yayın kontrol listesi](release/release-gates.md) |
| AI ajanlarının kuralları | [AGENTS.md](../AGENTS.md) |

M1–M11 kapsamında Flutter çekirdeği (`94/94` test yeşil, `0` analyzer hatası, `0` format farkı) ve `22` SQL migration hazırlandı. Sıradaki odaklar [canlı eksik listesinde](release/missing-items-checklist.md) Bölüm A (çift yönlü Drift sync, kalan `tally_api.*` grup/profil/rıza RPC’leri, Edge Functions, tasarım token’ları ve eksik `#02/#09/#10/#19` akışları) ile Bölüm B (Docker/pgTAP `GAP-B01` doğrulaması ve iOS/Android native üretim ayarları) olarak sıralıdır. Cihaz, hukuk, imza, bulut servis hesabı ve mağaza geçitleri (Bölüm C) bağımsız doğrulanır; ürün bugün yayın aşamasında değildir.

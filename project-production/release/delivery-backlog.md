# Üretim geliştirme backlog’u

> **Güncel Durum (2026-12-12):** Dalga 0–2’deki çekirdek işlerin yerel uygulama ve SQL tabanı **M1–M11** kapsamında yazılmıştır (`94/94` Flutter testi yeşil, `22` SQL migration hazır). Kalan somut uygulama, native/Docker doğrulaması ve dış geçitlerin güncel `[ ] / [x]` takibi için **[canlı eksik listesini (missing-items-checklist.md)](missing-items-checklist.md)** kullanın; sıfırdan Dalga 0/PoC başlatmayın.

Bu belge [mevcut ürün backlog’unu](../../project-planning/05-development/product-backlog.md) tamamlar. Epic ve story kimlikleri korunur. PR kayıtları [merkezi hazırlık kaydında](../production-readiness.md) durum, bağımlılık, kabul ve kanıt taşır. Her numaralı alt teslim bir PR/iş oturumu adayıdır; bir alt teslim 4 saati aşarsa aynı kimlik altında A/B gibi daha küçük, bağımsız testlenebilir parçalara böl. Bir üst koşulun başarısızlığı devam eden bağımsız işi durdurmaz, bağımlı işi bloke eder. P0, fixture ve commit/fresh-test kanıtı eklenmeden kapanmaz.

## Dalga 0 · Kaynak kesiti, PoC zemini

| Paket | Epic / teslim sırası | İşe hazır ilk doğrulama |
|---|---|---|
| PR-001 | E3/E4 · (1) Existing stale testi; (2) miss durumunda güncel snapshot ile UI ve hata; (3) iki store ve event sonrası değişiklik tarihi sabit | [Store ve görünüm regresyonu](../requirement-traceability.md#kanıt-ve-kaynak-kesiti) doğrulandı. Brave iki sekme edit/silme geçti. |
| PR-002 | E1 · (1) Platform/repo sahipliği ve tool matrisi; (2) ürün görüşmesi ve Q-01–Q-06 owner; (3) her IDE ile debug baseline kaydı | [Gate](release-gates.md), ön koşulu olmayan setup işi yapılmaz |
| PR-003 | E5 · (1) L10n/semantik tokenlar; (2) row/input/progress/button/error; (3) navigasyon shell ve golden | [Tasarım sistemi](../design/design-system.md) |
| PR-023 | E11 · (1) envanter/amaç/yaş/transfer; (2) hukuk ve ikincil işleyen teyidi; (3) consent/notice ledger fixture ve taslak onayı | [Uyum kanıtı](../compliance/kaynak-ve-yayin-kosullari.md), ürün karar kapısı |
| PR-004 | E1 · (1) pinlenmiş local Supabase; (2) base ACL/schema/grants ve seed; (3) repo CI lint/replay ve negatif pgTAP; (4) staging checks | Yerel 2 tenant, iki kurulumdan şema eşit |
| PR-005 | E1/E3 · (1) composition root/DI; (2) saf domain repository kontratı; (3) UI provider state ve typed failure; (4) sahte saat/ağ | [Flutter standardı](../implementation/01-flutter-implementation.md) |
| PR-006 | E3 · (1) canonical metric type/domain; (2) PG revisions/typed FK/check; (3) unit registry; (4) property/fixture corpus | Her tip ve sınır için shared client/server test |
| PR-041 | E1/E4 · (1) OpenAPI linti; (2) generated Dart DTO ve schema validation; (3) HTTP Problem/sync contract smoke; (4) N-1/N-2 fixture | [openapi.json](../implementation/openapi.json) sunucu ve istemci sözleşmesi |

## Dalga 1 · Temel veri, offline ve hesap

| Paket | Epic / teslim sırası | İşe hazır ilk doğrulama |
|---|---|---|
| PR-007 | E3/E4 · (1) numaralı Drift schema/keys; (2) atomik write+outbox ve shadow verisi; (3) secure storage/account key; (4) migration snapshots | Basit kayıt + pending outbox restart sonrası tutarlı |
| PR-008 | E3 · (1) legacy parser ve karantina; (2) deterministic IDs/decimal/time; (3) local migration marker; (4) hesap claim UI ve yeniden deneme | Bozuk satır korunur, çift import ve otomatik paylaşım yok |
| PR-009 | E4 · (1) receipt mutation/idempotency; (2) pull cursor/epoch; (3) scheduler/backoff; (4) cursor bittiğinde staged reset ve retry; (5) outbox aşımı görünümü | İki cihazda ACK kesintisi ve 100 offline kayıt |
| PR-011 | E3/E5 · (1) tracker+metric editor; (2) tipli kayıt ekranı; (3) backdate, hızlı counter, readonly menşe; (4) edit/delete/archive | US-302/303 ve source testleri |
| PR-012 | E3 · (1) 8 seed ve TR/EN; (2) preview ve copy; (3) katalog sürümü | US-301, şablon güncellemesi özel tracker’ı değiştirmez |
| PR-013 | E5 · (1) monotonic/start/end timer; (2) killed/crash recovery; (3) IANA bölme; (4) izin ve örnek cihaz | DST kısa/uzun gün, reboot ve sınır fixture |
| PR-020 | E2 · (1) Apple/Google callback ve OTP; (2) session keychain/profile; (3) reauth; (4) tenant/account switch ve bildirim token reset | Staging üç provider + offline, callback saldırı fixture |

## Dalga 2 · Tenant, gizlilik, hedef ve rapor

| Paket | Epic / teslim sırası | İşe hazır ilk doğrulama |
|---|---|---|
| PR-015 | E8 · (1) grup/roller/katılımlar; (2) davet hash/TTL/limit ve race; (3) leave/owner transfer; (4) ekranlar ve audit | US-801/802, own/member/outsider fixture |
| PR-016 | E3/E9 · (1) slot/semantic identity, explicit mapping; (2) kıyas ve conversion; (3) origin/source validator; (4) review, version/display | Aynı birim farklı anlam reddi |
| PR-017 | E9 · (1) share header ve selected items; (2) protected projection/access helper; (3) allowlist pick/revoke; (4) rollup dirty ve feed invalidation | US-901, raw leaks ve dedupe matrisi |
| PR-010 | E4/E8 · (1) CAS + tombstone; (2) two-device conflict UI; (3) group revocation/snapshot purge; (4) clock/lease ve pending private kayıt | Eski upsert silinen kaydı diriltmez, cache ve bütün UX kanalında kapanır |
| PR-014 | E6/E7 · (1) DB daily oracle ve grouping; (2) kişisel dönem/komparatör; (3) group pooled; (4) stats heatmap/streak/recompute; (5) rekor, istenen farklı dönemler | US-601, revised past entry ve missing≠zero |
| PR-018 | E9 · (1) opt-in ve trust filters; (2) total/frequency/consistency rank; (3) snapshot cursor tie; (4) minimal feed ve erişim temizleme | US-902, iki grup/rol ve stale cached projection |
| PR-019 | E11 · (1) reauth/export job/TTL; (2) deletion ledger/owner devir; (3) block/report; (4) tek seferli işlemler ve kasıtlı restore senaryosu | US-1101/1102, haklar kullanıcı ve audit kanıtı |
| PR-022 | E5/E7 · (1) TR+EN/açık+koyu, büyük yazı; (2) semantik focus; (3) archiving/units/recurrence Should kararının kod ve test teslimi | Gerçek platform ve ekran okuyucu matrix |
| PR-025 | E10 · (1) push preferences; (2) device token lifecycle; (3) FCM/APNs worker/queue; (4) min payload ve dead-letter | Üyelik geri alma/engelleme sonrası hassas bildirim yok |

## Dalga 3 · Yayınlanabilir aday, pilot ve mağazalar

| Paket | Epic / teslim sırası | İşe hazır ilk doğrulama |
|---|---|---|
| PR-021 | E1/E11 · (1) yedek envanteri/RPO; (2) izole restore; (3) storage yeniden bağlama ve deletion replay; (4) RTO owner onayı | [Operasyon runbook](../operations/operations-runbook.md) |
| PR-026 | E1 · (1) dev/staging/prod app IDs ve signing; (2) secret release CI; (3) artifact/hash/fingerprint; (4) native install | [Altyapı](../infrastructure/environments-delivery.md), harici adımlar ayrı |
| PR-027 | E11 · (1) allowlisted log/event; (2) dashboard/alerts/budget; (3) flag schema server enforcement; (4) triage/appeal on-call tabletop | [Analytics ve operasyon](../operations/) |
| PR-024 | E1/E3/E4/E11 · (1) 4 cihaz migration/integration; (2) perf; (3) auth/RLS/offline/idempotency; (4) accessibility ve failover; (5) acceptance matrix | p95, 100 kayıt, 0 kayıp/dupe/sızıntı |
| PR-028 | E11 · (1) güncel store beyan ve privacy data flow; (2) deletion web, destek, brand/metadata; (3) review hesap; (4) yayın onayı al | Platform ve ülke kanıt listesi |
| PR-029 | E1/E9 · (1) Alfa TestFlight/Play internal; (2) üç pilot ve 4. hafta; (3) crash/retention; (4) kabul/etme/pivot kaydı | [Aşama geçitleri](release-gates.md) |
| PR-039 | E1/E4 · (1) N/N-1/N-2 replay; (2) staging expand/rollback; (3) restore escalation; (4) signed candidate rollback tatbikatı | Restore ve permission replay kanıtı |

## Planlanan sonraki ürün aşamaları

Kapalı Beta reaksiyonu PR-030 ayrı flag ile PR-018/019’dan sonra ve PR-029 pilotu sırasında yürütülebilir. Aşağıdaki paketlerin açılışı orijinal roadmap’e ve gate’e bağlı. V1 çıkışını PR-040 olarak kapatmadan önce V1 kapsamı veya açık fazlama onayı olmalı.

| Paket | Aşama / teslim sırası | Beklenen ilk doğrulama |
|---|---|---|
| PR-030 | Beta · (1) reaction idempotency; (2) feed/blocked fixture | Shield ve duplicate toggle |
| PR-031 | V1 · (1) ek dönem ve kriterler; (2) recurr/period closes; (3) deterministic haftanın/ayın enleri/award; (4) cron summary ve geçmiş düzeltme | Ties, deadline, delete reevaluation |
| PR-033 | V1 · (1) formula registry; (2) passing derived sensitivity; (3) checklist, validation and optional rollup | Multi-source permission ve zero division |
| PR-034 | V1 · (1) moderator role; (2) panel approval/audit; (3) duyuru ve kurallar | Adil itiraz, role attenuation |
| PR-042 | V1/V1.x aday · (1) fiyat niyeti ve entitlement tasarımı; (2) onaylı StoreKit/Play Billing; (3) satın alım geri yükleme/iade ve rollout | Çekirdek ücretsiz, aynı hesapta hak ve iptal, store sandbox |
| PR-040 | E1 · (1) stage registry ve kontrol listesi; (2) kademeli yayın onayı; (3) 24 saat/7 gün alarmları ve rollback; (4) güncel release record | Aynı aktarılmış artifact ve stop owner |
| PR-032 | V1.x · (1) device adapter contract; (2) consent ve sample provenance; (3) reconnect/revoke; (4) launch flag | Gerçek HealthKit/Health Connect, per-field permission, bağımsız legal gate |
| PR-035 | V1.x · (1) event+RSVP; (2) comments/challenge/card; (3) CSV parse/provenance/dedupe | 3 ayrı, bağımsız release review |
| PR-036 | V2 · (1) Strava resmi hâl ve ticari onay; (2) private-only spike; (3) revoke/cache max ve hiçbir sosyal egress | Approval yoksa kapalı |
| PR-037 | V2 · (1) sağlayıcı kartı; (2) adapter ve quota; (3) sözleşmeli amaç ve silme | Approval yoksa kapalı |
| PR-038 | V2 · (1) public/enterprise risk ve destek; (2) recurring calendar/E2; (3) GPS viability ve privacy; (4) ayrı bütçe | Her özellik için owner ve yayın kararı |

## Tamamlanma kaydı örneği

Her PR kayıt satırına gerçek commit veya kaynak hash’i, komut ve kısa sonuç, platform/DB versiyonu, fixture ve risk notu, owner ve tarih eklenir. CI çıktısı, RLS predicate, API v1 davranışı ve platform test kanıtı ürün öyküsüyle izlenebilir. Uygulanabilir olmayan test için nedeni ve en dar alternatif kanıt yaz. Üretim anahtarları, PII ve gizli provider log’ları kabul kanıtına konmaz.

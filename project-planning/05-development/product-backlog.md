# Ürün Backlog'u

Görev boyutu: AI ajanına tek oturumda verilebilir (≤ yarım gün), bağımsız doğrulanabilir. Kısaltma: **DoD** aşağıda.

## Definition of Done (her görev)
Kod gözden geçirildi · birim/entegrasyon testi var ve geçiyor · lint/format temiz · yerelleştirme anahtarları eklendi · erişilebilirlik etiketi · PII loglanmıyor · RLS değişti ise permission testi eklendi · dokümantasyon güncellendi · gerçek cihazda duman testi (UI değişikliğinde).

## Epic listesi
| Epic | Ad | Aşama | Bağımlılık |
|---|---|---|---|
| E1 | Altyapı & CI/CD | PoC | — |
| E2 | Auth & Profil | MVP | E1 |
| E3 | Tracking Engine | MVP | E1 |
| E4 | Offline Sync | PoC/MVP | E3 |
| E5 | Hızlı Giriş UX | MVP | E3 |
| E6 | Goal Engine | MVP | E3 |
| E7 | Statistics Engine | MVP | E3,E4 |
| E8 | Gruplar & Üyelik | MVP | E2 |
| E9 | Paylaşım & Sıralama & Akış | MVP | E3,E8 |
| E10 | Bildirim | MVP | E2,E8 |
| E11 | Gizlilik, Silme, Dışa aktarma, Moderasyon | MVP | E2,E8 |
| E12 | Başarım, Özet, Rozet | V1 | E7,E9 |
| E13 | Etkinlik | V1x | E8 |
| E14 | Sağlık Entegrasyonları | V1x | E3,E4,E11 |
| E15 | Harici bulut entegrasyonları | V2 | E14 |

## Bağımlılık haritası
```mermaid
flowchart LR
  E1-->E2-->E8-->E9
  E1-->E3-->E4-->E7
  E3-->E5
  E3-->E6
  E8-->E10
  E8-->E11
  E9-->E12
  E7-->E12
  E3-->E14
  E11-->E14
```

## MVP kullanıcı hikâyeleri (örnek ayrıntı düzeyi; tamamı sprint planlamasında bölünür)
### E3 Tracking Engine
**US-301** Kullanıcı olarak şablondan tracker oluşturabilirim.
- AC: 8 şablon listelenir; seçilince metrik önizlemesi; oluşturunca kopya tracker; şablon değişse mevcut tracker etkilenmez.
- Görevler: T-301a `tracker_templates` seed (SQL) · T-301b Dart modelleri (freezed) · T-301c şablon galerisi UI · T-301d oluşturma use-case + test.
**US-302** Metrik tipine uygun giriş ve doğrulama yaparım.
- AC: mass için sum seçilemez; min/max aşımı reddedilir (UI + DB); birim dönüşümü kanonik saklanır.
- Görevler: T-302a tip kataloğu kodu · T-302b doğrulayıcılar + test tablosu · T-302c DB CHECK/trigger · T-302d birim dönüştürücü.
**US-303** Kayıt düzenler/silerim; istatistik güncellenir.
- AC: düzenleme `version++`; rollup yeniden hesaplanır; silme tombstone.

### E4 Offline Sync
**US-401** İnternetsiz kayıt girerim.
- AC: uçak modunda 100 kayıt; açınca hepsi sunucuda 1'er kez; sıra korunur.
- Görevler: T-401a Drift şeması + outbox · T-401b `sync_push` RPC · T-401c `sync_pull` imleç · T-401d çakışma (`version`) · T-401e yeniden deneme/backoff · T-401f entegrasyon testi (ağ kesme simülasyonu) **ve gerçek cihaz testi (ayrı)**.

### E8/E9 Grup & Paylaşım
**US-801** Grup kurar, davet linki üretirim.
- AC: link süreli/limitli; token hash'li; iptal edilebilir.
**US-802** Linkle katılır, tracker'lara katılımı seçerim.
**US-901** Kaydı birden çok gruba yansıtırım.
- AC: çip seçimiyle `entry_shares`; üye olmadığım gruba paylaşım reddedilir; sensitive tracker'da paylaşım yok; sonradan geri alabilirim.
- Görevler: T-901a RPC `share_entry` · T-901b RLS politikaları · T-901c **permission test matrisi (kullanıcı×grup×rol)** · T-901d UI çipler.
**US-902** Grup toplamı ve opsiyonel sıralama görürüm.
- AC: rekabet kapalıysa sıralama sekmesi yok; kriter toplam/sıklık/istikrar; güven rozeti görünür.

### E6 Goal Engine
**US-601** Bireysel/grup hedefi koyar veya koymam.
- AC: hedefsiz tracker'da halka yok; hedefle `goal_progress` doğru (haftada 5 gün örneği testlenir); lte hedefi dönem sonunda başarısız işaretlenir.

### E11 Gizlilik
**US-1101** Hesabımı silerim / verimi dışa aktarırım.
- AC: silme sonrası kullanıcı satırları yok; grup sahibi için devir zorunlu; export JSON+CSV 24 sa geçerli URL.
**US-1102** Engelleyip şikâyet ederim.

## Teknik borç listesi (başlangıç)
TD-1 SQLCipher kararı · TD-2 rollup trigger performans ölçümü · TD-3 sync için PowerSync/Electric değerlendirmesi (özel sync yük olursa) · TD-4 analitik olay şeması · TD-5 `entries` bölümleme planı · TD-6 Edge Function soğuk başlangıç ölçümü.

## Sürüm planı
0.1 PoC (dahili) → 0.5 Alpha → 0.8 Closed Beta → 0.9 Public Beta → **1.0** → 1.1 HealthKit/Health Connect → 1.2 Etkinlik → 2.0.

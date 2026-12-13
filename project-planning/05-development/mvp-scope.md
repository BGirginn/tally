# MVP Kapsamı

**MVP'nin tek amacı:** *"Bir çalışma/alışkanlık grubu, harici entegrasyon olmadan, haftalarca bu uygulamada kayıt tutuyor mu?"* sorusunu yanıtlamak (H1–H4). Ölçüt: 3 pilot grupta 4. hafta retention ≥ %50 (grup bazlı: haftada ≥1 kayıt giren üye oranı) [H, eşik tartışılabilir].

## MoSCoW
| | Özellikler |
|---|---|
| **Must** | Auth (Apple/Google/OTP) · profil · 8 şablon + özel tracker · metrik tipleri (number, counter, duration, distance, mass, boolean, category, text, datetime) · hızlı kayıt (1-dokunuş, adımlayıcı, kronometre, geriye dönük) · offline + sync · hedefsiz takip · bireysel + grup ortak hedef · günlük/haftalık/aylık istatistik, streak, rekor, heatmap · özel grup, davet linki, roller (owner/admin/member) · tracker katılımı · kaydı çoklu gruba yansıtma (`entry_shares`) · grup toplam görünümü + opsiyonel sıralama (toplam, sıklık, istikrar) · minimal akış · temel push · engelle/şikâyet · hesap silme + dışa aktarma · KVKK aydınlatma/rıza · TR+EN · koyu/açık tema |
| **Should** | Tekrarlı kayıt · reaksiyon (Beta'ya kaydırılabilir) · tracker arşivleme · birim tercihi (metrik/imperyal) |
| **Could** | Checklist · basit haftalık özet push |
| **Won't (MVP)** | Harici entegrasyonlar (hepsi) · kendi GPS · herkese açık topluluk/keşif · kurumsal · etkinlik · yorum · challenge · paylaşılabilir kart · rozet · admin web paneli · takvim |

## Teknik görevler (üst düzey)
Supabase şema + RLS + permission testleri · Drift şeması + outbox/sync · Tracking/Goal/Statistics modülleri · Auth akışları · grup/davet · push (FCM/APNs) · CI/CD · yerelleştirme · analitik (PII'sız).

## Bağımlılıklar
Apple Developer + Google Play hesapları (Beta için) · Supabase EU projeleri (dev/staging/prod) · KVKK aydınlatma/rıza metinleri (taslak: avukat) · uygulama adı + marka (mağaza için).

## Kabul kriterleri (MVP çıkışı)
1. Tüm Must hikâyeleri kabul kriterlerini geçer (`product-backlog.md`).
2. **Permission test paketi %100 geçer**; gruplar arası sızıntı testi 0 bulgu.
3. Offline senaryo: 100 kayıt internetsiz → bağlanınca 0 kayıp, 0 mükerrer (gerçek cihazlarda 2 iOS + 2 Android).
4. Crash-free session ≥ %99 (dahili alpha, ≥ 200 oturum) [H].
5. Kayıt ekleme p95 < 300 ms (gerçek cihaz).
6. Hesap silme ve dışa aktarma uçtan uca çalışır.
7. Erişilebilirlik temel kontrol listesi geçti.

## Riskler
Kapsam şişmesi (en büyük risk) · RLS karmaşıklığı · sync çakışmaları · iOS arka plan/bildirim davranışı · App Review (UGC: akış/rapor) [?].

## Tahmini iş yükü
**~12 kişi-hafta** (tek geliştirici + AI kod ajanları) [T]; belirsizlik ±%40.

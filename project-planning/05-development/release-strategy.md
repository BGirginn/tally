# Yayın Stratejisi

## Kanallar
Dahili (TestFlight internal / Play internal) → Kapalı beta (TestFlight external, Play closed) → Genel beta (açık test) → Aşamalı yayın (Play %10→%50→%100; iOS aşamalı sürüm otomatik).

## Mağaza hazırlığı (kontrol listesi)
| Madde | Apple | Google |
|---|---|---|
| Geliştirici hesabı | Apple Developer Program (yıllık ücret [?]) | Play Console (bir kerelik ücret [?]) |
| Gizlilik beyanı | App Privacy etiketi; gizlilik politikası URL | Data Safety formu; Health apps beyanı (sağlık verisi/Health Connect varsa) [D] |
| UGC | Rapor/engelle/moderasyon iletişimi [?] | Kullanıcı üretimi içerik politikası [?] |
| Hesap silme | Uygulama içi başlatma [?] | Web silme URL'i + uygulama içi [?] |
| Yaş sınıfı | 12+/13+ değerlendirmesi (öğrenci kullanıcılar; <13/18 politikası: KVKK ve mağaza kuralları avukatla) | Aynı |
| Varlıklar | Ekran görüntüleri TR/EN, açıklama, anahtar kelime | Aynı + özellik grafiği |
| Test hesabı | Review için demo hesap + grup | Aynı |

**Reşit olmayanlar [Ç]:** Segment A (lise öğrencileri) 18 yaş altı içerir → ebeveyn onayı/yaş doğrulama ve çocuk verisi kuralları (KVKK/GDPR/mağaza) **MVP öncesi avukat görüşü** (Q-05) — açık risk R-09.

## Sürüm yönetimi
SemVer; `min_supported_build` zorunlu güncelleme; veritabanı migrasyonları **geri uyumlu** (expand → migrate → contract); özellik bayrakları (uzak yapılandırma) ile riskli özellikleri kademeli açma; geri alma planı (önceki build + feature flag kapama).

## Bakım ve güncelleme
Aylık: bağımlılık güncelleme, güvenlik yamaları. Üç aylık: yedek geri yükleme tatbikatı, maliyet incelemesi, politika tarama (Strava/Garmin/Google/Apple değişiklikleri). Entegrasyon sağlık panosu: API durumları ve kota. Platform yıllık sürümleri (iOS/Android yeni sürümler) için uyum sprinti.

## Destek ve geri bildirim
Uygulama içi "Sorun bildir" (ekran + log izinli), e-posta, mağaza yorum yanıt şablonları, haftalık geri bildirim ritmi (Beta).

## Yayın kapısı (V1.0)
MVP kabul + Beta çıkış kriterleri + permission/güvenlik raporu + hukuk onayı + mağaza kontrol listesi tamam + geri alma tatbikatı.

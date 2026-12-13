# Özellik Envanteri (tam kapasite) ve Aşama Dağılımı

Aşamalar: **MVP** → Alpha (dahili) → Beta (kapalı) → **V1.0** → **V1.x** → **V2.0** → Uzun vade. Detay kapsam: `05-development/mvp-scope.md`.

| Alan | Özellik | MoSCoW | Aşama |
|---|---|---|---|
| Hesap | Apple/Google/e-posta OTP girişi, profil, hesap silme, veri dışa aktarma | M | MVP |
| Tracker | Şablon kütüphanesi (8 şablon), özel tracker, metrik tipleri (10) | M | MVP |
| Tracker | Checklist, türetilmiş metrik (sabit formüller) | S | V1 |
| Giriş | 1-dokunuş, hızlı kayıt, kronometre, geriye dönük, tekrarlı | M | MVP |
| Giriş | Offline kayıt + senkron | M | MVP |
| Giriş | CSV içe aktarma | C | V1x |
| Giriş | Kendi GPS kaydı | W | V2 (değerlendirme) |
| Hedef | Hedefsiz, bireysel, grup ortak, istikrar | M | MVP |
| Hedef | Tekrarlayan hedef, tarihli hedef, aralık hedefi | S | V1 |
| İstatistik | Gün/hafta/ay, toplam/ort., streak, rekor, heatmap | M | MVP |
| İstatistik | Yıl, özel aralık, dönem karşılaştırma, trend, haftalık/aylık rapor | S | V1 |
| Grup | Özel grup, davet linki, roller, tracker katılımı | M | MVP |
| Grup | Moderatör, duyuru, kurallar, liste bazlı izin | S | V1 |
| Grup | Herkese açık topluluk, keşfet, kurumsal grup | W | V2 |
| Sosyal | Aktivite akışı (minimal), reaksiyon | S | MVP(akış)/Beta(reaksiyon) |
| Sosyal | Liderlik tablosu (toplam, sıklık, istikrar), haftanın/ayın eni | M/S | MVP (toplam) / V1 |
| Sosyal | Rozet/başarım, özelleştirilebilir kategoriler | S | V1 |
| Sosyal | Yorum, challenge, paylaşılabilir kart | C | V1x |
| Etkinlik | Etkinlik + RSVP + hatırlatma | C | V1x |
| Etkinlik | Tekrarlı etkinlik, takvim, etkinlik→kayıt | C | V2 |
| Entegrasyon | HealthKit, Health Connect (kullanıcının kendi verisi) | S | V1x |
| Entegrasyon | Garmin, Google Health API (Fitbit), Samsung Health*, takvimler, besin DB, GitHub | C | V2 |
| Entegrasyon | Strava (yalnızca kişisel/özel görünüm, hukuki doğrulama sonrası) | W→C | V2 |
| Bildirim | Push (hatırlatma, grup olayı), haftalık özet | M/S | MVP (temel) / V1 |
| Güvenlik | Engelle/şikâyet, moderasyon paneli (admin) | M | MVP (engelle/şikâyet) / V1 (panel) |
| Platform | Web/masaüstü | W | Uzun vade |

\* Samsung Health [?]: Android'de Health Connect üzerinden gelebileceği çıkarımı doğrulanmadı.

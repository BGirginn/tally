# Temel Kullanım Senaryoları

| ID | Senaryo | Aktör | Sonuç | Aşama |
|---|---|---|---|---|
| UC-1 | Çalışma grubu kurar, "Ders Süresi" ve "Çözülen Soru" tracker'ları ekler, hedefsiz kayıt | Grup sahibi | Günlük/haftalık grup toplamı görünür | MVP |
| UC-2 | Üye kronometreyle çalışır, kaydı 2 gruba yansıtır | Üye | Tek giriş, iki grupta görünür | MVP |
| UC-3 | Üye bireysel hedef koyar (haftada 5 gün), grup ortak hedef (100 saat/hafta) | Üye/Admin | İlerleme % ve mutlak değer | MVP |
| UC-4 | Hassas tracker (kilo) kişisel kalır, sıralamaya girmez | Üye | Gizlilik varsayılanı | MVP |
| UC-5 | İnternetsiz kayıt, bağlanınca senkron, çift kayıt oluşmaz | Üye | Idempotent sync | MVP |
| UC-6 | Üye gruptan ayrılır; katkılarının grup görünümünden kaldırılmasını seçer | Üye | Veri sahipliği | MVP |
| UC-7 | Haftanın en istikrarlısı rozeti | Sistem | Rozet + feed | V1 |
| UC-8 | Koşu kulübü HealthKit/Health Connect'ten kendi koşusunu içe aktarır, gruba izinle yansıtır | Üye | Cihaz kaynaklı etiketli kayıt | V1x |
| UC-9 | Pazar sabahı grup koşusu etkinliği, RSVP | Admin/Üye | Katılımcı listesi | V1x |
| UC-10 | Hesap silme / veri dışa aktarma | Üye | KVKK hakları | MVP |
| UC-11 | Kullanıcı engelleme / şikâyet | Üye | Moderasyon kuyruğu | MVP |
| UC-12 | Kişisel kullanım (grupsuz) | Üye | Tam işlev | MVP |

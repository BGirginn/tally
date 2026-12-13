# Ekran Envanteri (22 ekran)

Kısaltmalar: **BD** boş durum · **HD** hata durumu · **YD** yükleme durumu · **Y** yetki/gizlilik. Aşama: M=MVP, V1, V1x, V2.

| # | Ekran | Amaç | Temel bileşenler | Etkileşim / Navigasyon | BD / HD / YD | Y (yetki-gizlilik) | Aşama |
|---|---|---|---|---|---|---|---|
| 1 | Onboarding | Değeri 3 ekranda anlat | 3 sayfa, atla | → Giriş | BD yok / — / — | — | M |
| 2 | Giriş/Kayıt | Kimlik | Apple, Google, e-posta OTP, KVKK aydınlatma + rıza onay kutuları | → Şablon seç | HD: OTP hatalı, ağ yok | Rıza kaydı sürümlü saklanır | M |
| 3 | Bugün (ana) | Günlük kayıt ve durum | Tracker satırları, seri, hedef ilerleme, zil | → Tracker detay, Hızlı kayıt | BD: "İlk tracker'ını ekle" / HD: senkron uyarı şeridi / YD: iskelet | Yalnızca kendi verisi | M |
| 4 | Kişisel takip alanı | Tüm tracker'ları yönet | Liste, arşiv, sıralama, şablon ekle | → Detay, Yeni | BD: şablon öner | Kendi verisi | M |
| 5 | Gruplar | Grup listesi | Liste, davet kodu gir, yeni grup | → Grup detay | BD: "Grup kur veya katıl" | Üyelik gerekli | M |
| 6 | Grup detay | Grup merkezi | Sekmeler: Akış, Tracker'lar, Sıralama, Üyeler; özet şerit | → alt ekranlar | BD: "İlk tracker'ı ekle" / HD: erişim kaldırıldı | RLS: yalnızca üye | M |
| 7 | Takip listesi detay | Tracker kayıtları + istatistik özeti | Metrik başlıkları, kayıt listesi, filtre, düzenle | → Kayıt düzenle, Hedef | BD: ilk kayıt çağrısı | Sahip düzenler; grup tracker'ında admin yapılandırır | M |
| 8 | Yeni takip listesi | Şablondan/özelden oluştur | Şablon galerisi, metrik editörü (tip, birim, toplama, doğrulama), gizlilik sınıfı, grup mu kişisel mi | → Önizleme → Kaydet | HD: doğrulama (aynı ad, uygunsuz toplama uyarısı) | Sensitive sınıf seçilirse sıralama kapalı | M |
| 9 | Hızlı veri girişi | ≤5 sn kayıt | Bottom sheet, adımlayıcı, çipler, paylaşım çipleri, kronometre | Kaydet → Bugün | HD: doğrulama / YD yok (yerel) | Paylaşım çipleri yalnızca üye olunan gruplar | M |
| 10 | Aktivite kaydı (detay/düzenle) | Tek kaydı görüntüle/düzenle/sil | Alanlar, kaynak rozeti, paylaşım listesi, geçmiş | → Düzenle/Sil | HD: çakışma | Cihaz kaynaklı kayıt salt-okunur değer | M |
| 11 | İstatistikler | Geri bakış | Dönem seçici, grafikler, heatmap, rekorlar, karşılaştırma | → Tracker istatistik | BD: "3 kayıttan sonra trend" / YD: iskelet | Kendi verisi | M (gün/hafta/ay) V1 (yıl/özel) |
| 12 | Hedefler | Hedef yönetimi | Liste (bireysel/grup), ilerleme, düzenle | → Hedef editör | BD: "Hedefsiz de olur" | Grup hedefini admin yönetir | M |
| 13 | Liderlik tabloları | Karşılaştırma | Dönem + ölçüt seçici, sıra listesi, güven rozetleri, "ben" sabit satır | → Üye profili | BD: "Sıralama kapalı" / HD: veri eksik | Sensitive tracker'da yok; üye gizleyebilir (opt-out) | M (toplam) V1 |
| 14 | Haftanın/ayın enleri | Kutlama özeti | Başlık kategorileri, kısa liste | → Grup detay | BD: dönem bitmeden yok | Rekabet kapalıysa gizli | V1 |
| 15 | Aktivite akışı | Grup olayları | Zaman sıralı satırlar, reaksiyon (Beta) | → Kayıt/Üye | BD: "Henüz hareket yok" | Yalnızca paylaşılmış kayıtlar | M |
| 16 | Etkinlikler | Grup etkinlikleri | Liste, RSVP, detay, hatırlatma | → Etkinlik detay | BD: "Etkinlik planla" | Admin oluşturur | V1x |
| 17 | Bildirimler | Gelen kutusu | Liste, okundu, tür filtresi | → İlgili ekran | BD: "Temiz" | Ayarlardan tür bazlı kapatma | M |
| 18 | Entegrasyon yönetimi | Bağlantılar | Servis kartları, bağlan/kes, **ne paylaşılır** | → OAuth/izin | HD: izin reddedildi / senkron hata | Her entegrasyon için paylaşım opt-in | V1x |
| 19 | Profil | Kimlik | Ad, avatar, istatistik özeti, rozetler (V1) | → Ayarlar | — | Profil görünürlüğü: grup üyeleri | M |
| 20 | Ayarlar | Tercihler | Bildirim, birim sistemi, saat dilimi, hafta başlangıcı, dil, tema | — | — | — | M |
| 21 | Gizlilik | Veri kontrolü | Paylaşım özeti, engellenenler, dışa aktar, hesabı sil, rıza yönetimi | → Akışlar F7 | HD: yeniden doğrulama gerekli | Kritik işlemler yeniden kimlik doğrulama | M |
| 22 | Grup keşfetme | Açık gruplar | Arama, kategori, katıl | → Grup önizleme | BD: sonuç yok | Moderasyon + yaş/politika kısıtları | V2 |

## Ek ekranlar (gerekli, tabloda sayılmayan)
Davet katıl önizleme, tracker'a katıl (katılım tercihi), şablon önizleme, kayıt paylaşım düzenleme, rapor/engelle, grup ayarları/kurallar, üye profili, hedef editör, bildirim izin istemi, hesap silme onayı.

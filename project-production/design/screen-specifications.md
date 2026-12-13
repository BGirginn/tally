# Ekran sözleşmeleri

**Durum (2026-12-12):** Rotalar Flutter navigasyonu için sözleşme adayıdır. M1–M11 kapsamında `#01 OnboardingScreen`, `#03 Bugün`, `#04 Kişisel Takipler`, `#05–#08 Grup & Detay`, `#11 İçgörü Önizleme`, `#14–#16 Etkinlik/Challenge`, `#17 Bildirim Gelen Kutusu`, `#20 Hesap` ve `#21–#22 Veri/Gizlilik` ekranları yerelde eklendi; ancak **`#02` Kayıt sonrası Profil Tamamlama & KVKK Rıza**, **`#09` Hızlı Veri Girişi alt çarşafı**, **`#10` Kayıt Detay & Paylaşım Yönetimi**, **`#19` Kişisel/Üye Profili** ile `#11` trend grafiği/veri tablosu/tam ay takvimi ve `StateBanner`/`Skeleton` mikro-UX bileşenleri (`GAP-A11`, `GAP-A12`, `GAP-A13`) henüz açıktır ([canlı eksik listesi](../release/missing-items-checklist.md)). Envanterin 22 numarası korunur. [Yerel kaynak](../../app/lib/main.dart) · [Ekran envanteri](../../project-planning/03-design/screen-inventory.md) · [Kullanıcı akışları F1–F8](../../project-planning/03-design/user-flows.md) · [Tasarım sistemi](design-system.md)

## Navigasyon ve izin

Ana kabuk Bugün, Gruplar, İstatistik ve Ben rotalarının kaydırma ve geri yığınını ayrı tutar. Merkez + geçerli oturumla `/entry/new` alt çarşafını açar. Grup sekmelerinde URL ve seçili sekme birlikte güncellenir. Modal iptalinde açan bileşen odağı geri alır. Rota argümanları opak kimlik veya izinli enum, kullanıcı adı ve değerler ekrana veri erişim sonucu olarak gelir.

Üyelik ve rol kontrolü sunucuda yapılır. UI ilgili yetenekler gelene kadar korumalı eylemleri sunmaz. Geçersiz rota, başka kullanıcıya ait içerik, engel veya yetki iptali aynı erişilemiyor durumuna gider. Ekranda veya geri yığınında izin dışı veriyi tutma. Oturumsuz derin bağlantı, girişten sonra aynı rota için yetki yeniden kontrol edilerek açılır. Davet token'ı geçici bellekte kalır, log ve analitiğe alınmaz. Son bilinen yetkili grup içeriği çevrimdışı ayrı hesap kapsamından gelir ve güncelliği işaretlenir. Üyelik iptali öğrenildiğinde grup önbelleği, bildirim önizlemeleri ve geri yığını temizlenir. Gönderim anında reddedilen grup paylaşımı kişisel yerel kaydı korur.

Ortak UI durumları tasarım sistemindeki ilk yükleme, boş, hazır, arka plan yenileme, çevrimdışı, kurtarılabilir hata ve yetki kaybıdır. Aşağıda her ekranın ayrışan durumları verilir. Kayıt yerelde kabul edildiğinde form kapanabilir. Grup paylaşımı sunucu onayı gelene kadar bekliyor olarak görünür. Ağ gerektiren gizlilik/üyelik işlemleri sonuç ekranda doğrulanana kadar bekliyor olarak kalır.

## 01. Onboarding · MVP

- **Rota ve içerik:** `/welcome`. İlk açılışta 3 sayfa, kişisel takip, isteğe bağlı hedef ve paylaşım. “İleri”, “Atla”, “Başla” → giriş. Sonradan açılışta tamamlanma yerel tutulur.
- **Durum ve izin:** Oturumsuz açık. İlk açılış çevrimdışı da gezilir. Harici resim ve ağ zorunluluğu yok.
- **Kabul:** Kaydırma dışındaki düğmelerle tüm sayfalar gezilir. Ekran okuyucu “Sayfa 2 / 3” bilgisini duyurur. Atla her sayfadan girişe gider.

## 02. Giriş / kayıt · MVP

- **Rota ve içerik:** `/auth`. Apple, Google, e-posta OTP, OTP alt adımı, aydınlatma ve ayrı amaç bazlı rıza/koşul arayüzü. Başarı → bekleyen izinli bağlantı veya şablon seçimi. Dönüşte profili tamamlanmış kullanıcı → Bugün.
- **Durum ve izin:** Gönderiliyor, doğrulanıyor, geçersiz/süresi dolmuş OTP, oran sınırı, OAuth iptali ve ağ hatası. Zorunlu koşul ve isteğe bağlı rıza ayrı kontrol. Onayın belge sürümü, zaman ve amaç kaydı sunucuda.
- **Kabul:** Ekran okuyucu ve SMS otomatik doldurma OTP alanını erişebilir. Süresi dolan kodda yeniden gönderim ve bekleme açıklaması var. Başarısız girişte hesap varlığı belirtilmez. Ağ kesintisinde e-posta alanı korunur.

## 03. Bugün · MVP

- **Rota ve içerik:** `/today`. Tarih, kendi takip satırları, günlük değer, seri ve varsa hedef, bildirim zili. + hızlı giriş, satır takip detayı, “Tüm takipler” kişisel takip alanı.
- **Durum ve izin:** İlk açılış iskeleti, boş “İlk takibini ekle”, yerel veriyle çevrimdışı şerit, kayıt başına bekleyen/hatalı senkron. Yalnızca kendi hesabı.
- **Kabul:** Hedefli ve hedefsiz satır ekran okuyucuda ayrışır. Gece yarısı/saat dilimi değişince günlük toplam güncellenir. Uçak modunda oluşturulan kayıt uygulama yeniden açılınca görünür.

## 04. Kişisel takip alanı · MVP

- **Rota ve içerik:** `/trackers`. Sahip olunan aktif takipler, sırala, şablondan/özelden ekle, detay. Arşivleme MVP Should, yoksa arşiv kontrolü sunulmaz.
- **Durum ve izin:** Boş durumda şablon önerisi. Çevrimdışında yerel listede son durum. Sahip yönetir, rol tabanlı grup takibi ayrı bağlamda açılır. Sıralama tercihi ağ hatasında kaybolmaz veya geri alındığı açıklanır.
- **Kabul:** Açık düğmelerle sıralama mümkün. Uzun ad ve büyük yazıda eylemler görünür. Arşiv varsa arşivli takip hızlı girişte seçilemez ve geçmişi görüntülenir.

## 05. Gruplar · MVP

- **Rota ve içerik:** `/groups`. Aktif üyelik listesi, “Grup kur”, “Davetle katıl”. Grup kartı ayrıntıya, link/kod geçerli ise davet önizlemeye gider.
- **Durum ve izin:** Boş “Grup kur veya katıl”, ağ yoksa katılma/oluşturma açıklaması, geçersiz/süresi dolmuş davette genel durum. Liste aktif üyeliklerden oluşur.
- **Kabul:** Davet kodu yapıştırılabilir. Kullanılmış davet başkasının grubunu ifşa etmez. Kaybolan üyelik satırı güncellemede kalkar.

## 06. Grup detay · MVP

- **Rota ve içerik:** `/groups/:groupId`. Özet ve Akış, Takipler, koşullu Sıralama, Üyeler; V1.x Etkinlikler. Yetkili owner/admin için yönetim ve davet. Üye katılım tercihine ve ayrılmaya erişir.
- **Durum ve izin:** Yükleniyor, henüz takip yok, yetki kaybı, çevrimdışı önbellek. Aktif üye okur. Admin takip/hedef/davet/üye ayarları, owner devir ve grup silme.
- **Kabul:** Sekmeler seçili durumu duyurur, rekabet kapalıyken sıralama görünmez. Rol iptali açık ekranı günceller. Ayrılma “katkılar kalsın/kaldırılsın” seçimini belirtir ve owner devir yapmadan ilerlemez.

## 07. Takip detayı · MVP

- **Rota ve içerik:** Kişisel `/trackers/:trackerId`, grup `/groups/:groupId/trackers/:trackerId`. Metrikler, kayıt listesi, dönem filtresi, kaynak, hedef ve ilerleme. Kayıt satırı #10, yeni kayıt #09, hedef #12.
- **Durum ve izin:** İlk kayıt boşluğu, dönem filtresi boş, yükleniyor, çevrimdışı yerel kişisel kayıtlar. Kişisel takip sahibi düzenler, grup yapılandırmasını owner/admin düzenler. Üye yalnızca yetkili grup görünümünü okur ve katılımını yönetir.
- **Kabul:** Filtre ve birim ekran okuyucuda okunur. Gruplar arası yanlış kimlik erişilemiyor döndürür. Üye, başka üyenin kaydına düzenleme eylemi görmez.

## 08. Yeni takip · MVP

- **Rota ve içerik:** `/trackers/new`, yönetim bağlamında `/groups/:groupId/trackers/new`. Sekiz şablon + özel, aynı ekranda önizleme ve metrik editörü. Metrik adı/tip/birim/toplama/sınırlar, gizlilik sınıfı, kaydet.
- **Durum ve izin:** Şablon yükleniyor/yeniden dene, taslak, yinelenen ad, uygunsuz toplama ve sınır hatası. Kişisel kullanıcı kendisi için, grup owner/admin grup bağlamında oluşturur. Hassas sınıf grup paylaşımı ve sıralama için uygun değil.
- **Kabul:** Önizlemeden alanlara dönünce taslak korunur. `mass → sum` reddedilir. FR-T3 kapsamındaki on tip uygun alan sunar (number, duration, distance, mass, energy, boolean, counter, category, text, datetime). Enerji kişisel ve hassas olarak uygulanır. Kaydetmeden geri giderken taslaktan vazgeçme onayı var.

## 09. Hızlı veri girişi · MVP

- **Rota ve içerik:** `/entry/new` modal, isteğe bağlı takip kimliği. Son kullanılan takip, ana metrik, “Diğer alanlar”, adımlayıcı, hızlı değer çipleri, süre için kronometre, geriye dönük tarih, grup paylaşım çipleri ve Kaydet.
- **Durum ve izin:** Takip yoksa #08, doğrulama hatası, yerelde kaydedildi ve senkron bekliyor. Yalnızca kendi kaydı. Çipler yetkili grup tracker katılımlarıyla sınırlı. Hassas kayıt paylaşım kontrolü açılmaz.
- **Kabul:** Hızlı kayıt medyanı ≤5 sn tasarım hedefi, fiziksel cihaz yerel yazım p95 <300 ms MVP kapısı. Tek dokunuşta tek kayıt, form kapandıktan sonra yerel sonuç görünür. Başlat/durdur uygulama arka planından dönüşte doğru değeri verir.

## 10. Aktivite kaydı · MVP

- **Rota ve içerik:** Kişisel `/entries/:entryId`, paylaşım görünümü `/groups/:groupId/entries/:entryId`. Değerler, tarih, kaynak, düzenleme bilgisi, paylaşım yönetimi. Kişisel kayıtta düzenle ve sil onayı, grup görünümünde rapor.
- **Durum ve izin:** Bekleyen yazım, çakışma, paylaşımı geri alınmış, silinmiş/yetkisiz genel durum. Sahip düzenler/siler. Grup üyesi yalnızca o bağlamda sunulan paylaşımı okur. V1.x cihaz kaynağı değeri salt okunur.
- **Kabul:** Çakışmada sunucu sürümü ve izinli yerel taslak açıkça ayrılır. Silme/geri alma sonrası grup özeti yenilenir. Bildirimle eski paylaşıma girme önbellekten içeriği açmaz.

## 11. İstatistikler · MVP, V1 genişletmesi

- **Rota ve içerik:** `/stats`, `/stats/trackers/:trackerId`. Dönem, trend, heatmap, rekor, seri, veri tablosu. Gün/hafta/ay MVP, yıl ve özel aralık V1.
- **Durum ve izin:** İlk yükleme, az kayıt, filtrede sonuç yok, çevrimdışı kişisel toplam, sunucu verisi güncel değil. Boş ve sıfır ayrılır. Yalnızca kendi takibi.
- **Kabul:** “3 kayıttan sonra trend” koşulu trend bileşenine uygulanır. Grafik tablosu ve tarih/birim okunur. Saat dilimi değişimi ve eksik gün sonucu doğrulanır.

## 12. Hedefler · MVP, V1 genişletmesi

- **Rota ve içerik:** `/goals`, `/groups/:groupId/goals`. Dönem, mevcut hedefler, değer/eşik ve ilerleme. Hedef editörü takip ve metrik bağlamıyla açılır.
- **Durum ve izin:** Hedef yok, sürüyor, tamamlandı, dönem bitti, hata. Kişisel takip sahibi ve grup owner/admin oluşturur/düzenler, grup üyesi ortak hedefi okur.
- **Kabul:** İsteğe bağlı hedef boş durumda baskı yaratmaz. FR-G2 uyarınca kişisel hedefler ≥, ≤, aralık ve = ile gün/hafta/ay/yıl/özel dönemleri MVP’de destekler. Haftalık gün sayısı için eşik ve sonuç ayrı okunur, eşik hatasında taslak korunur. Otomatik yeni dönemli tekrar V1. İstatistik rotasının yıl/özel aralığı V1 kuralıyla ayrı takvimlenir. [Ürün gereksinimleri](../../project-planning/01-product/product-requirements.md)

## 13. Liderlik tabloları · MVP, V1 genişletmesi

- **Rota ve içerik:** `/groups/:groupId/leaderboard`. Takip/metrik/dönem/ölçüt, sıra, ben satırı, kaynak karışımı ve düzenlendi etiketi. Üye profil bağlantısı ve kendi katılım gizliliği.
- **Durum ve izin:** Rekabet kapalı ya da hassas takipte sekme yok, derin bağlantıda genel kısıt durumu. Boş veri ve hata ayrılır. Yalnızca aktif üyeler, opt-out olan satırlar görünmez, grup özeti ayrı kalır.
- **Kabul:** MVP kapsamı ve US-902 uyarınca toplam/sıklık/istikrar desteklenir. Ekran envanterindeki “M (toplam)” ibaresinden bu nedenle ayrılır. V1 ortalama, hedef yüzdesi, gelişim ve rekor ekler. Eşitlik eş sıra, okuma sırası sıra-ad-değer-birim-kaynak. Sıralamada kaynak eşiği ve blok görünürlüğü test edilir. [MVP kapsamı](../../project-planning/05-development/mvp-scope.md) · [US-902](../../project-planning/05-development/product-backlog.md)

## 14. Haftanın / ayın enleri · V1

- **Rota ve içerik:** `/groups/:groupId/highlights`. Kapanan dönem, kategori, birlikte kutlanan eşit sıralar ve grup detaya dönüş.
- **Durum ve izin:** Dönem açık veya uygun veri yok, geçici hesaplama hatası. Aktif üyelik, rekabet açık ve hassas olmayan takipler.
- **Kabul:** Beraberlikte alfabetik sıra kazanan sırası gibi sunulmaz. Opt-out ya da rekabet kapama sonrası eski özet misafire veya yetkisiz üyeye açılmaz.

## 15. Aktivite akışı · MVP

- **Rota ve içerik:** `/groups/:groupId/feed`. Zaman sıralı olaylar, kaynak, izinli kayıt/profil bağlantısı, rapor/engelle. Reaksiyon kapalı beta hedefi, yorum V1.x.
- **Durum ve izin:** İlk yükleme, boş “Henüz hareket yok”, sayfalama hatası, çevrimdışı eski veri, paylaşımı kaldırılmış olay. Okuma üyelik ve paylaşım bağlamıyla sınırlı. Engellenen kişiler gösterilmez.
- **Kabul:** Yenileme ekran okuyucu odağını sıçratmaz. Paylaşım geri çekilince ilgili olay kaybolur. Gizli, engellenmiş veya silinmiş kayıtların önizlemesi kalmaz.

## 16. Etkinlikler · V1.x

- **Rota ve içerik:** `/groups/:groupId/events`, `/groups/:groupId/events/:eventId`. Liste, detay, yerel saat, RSVP, hatırlatma.
- **Durum ve izin:** Boş, geçmiş, iptal, RSVP bekliyor ve ağ hatası. Owner/admin oluşturur, aktif üye yanıt verir. Bildirim isteğe bağlı.
- **Kabul:** Saat dilimi ve RSVP durumu okunur. Tekrar gönderim ikinci RSVP oluşturmaz. İptal edilince hatırlatma düşer.

## 17. Bildirimler · MVP

- **Rota ve içerik:** `/notifications`. Gelen kutusu, okunmamış durumu, tür filtresi, okundu değişikliği ve ilgili hedef. Sistem push izni ayrı.
- **Durum ve izin:** Boş, ağ hatası, push izni kapalı, silinmiş/yetkisiz hedef. Yalnızca alıcının kutusu. Push kapalıyken uygulama içi kutu kullanılabilir.
- **Kabul:** Okunmamış durum renk dışında metin/semantik taşır. Bildirimin içeriği kilit ekranında hassas değer içermez. Eski grup bildirimi hedef açılırken yeniden yetkilendirilir.

## 18. Entegrasyon yönetimi · V1.x

- **Rota ve içerik:** `/me/integrations`. HealthKit / Health Connect kartları, bağla/kes, izin kategorisi, son senkron, paylaşım açıklaması.
- **Durum ve izin:** Platform desteği yok, izin kısmi/reddedildi/geri alındı, bağlanıyor, hata, bağlı. Hesap sahibi ve OS izni gerekir. Sosyal görünürlük yalnızca ürün izin matrisi elverirse ayrı opt-in ile açılır.
- **Kabul:** Bağlanmadan önce veri kullanımı okunur. Bir izin reddedilirse diğer izinler otomatik genişlemez. Bağlantıyı kesince yeni okuma durur.

## 19. Profil · MVP, V1 genişletmesi

- **Rota ve içerik:** `/me`, grup kapsamlı `/groups/:groupId/members/:memberId`. Ad, avatar, kendi özetin, Ayarlar/Gizlilik. Üye profilinde yalnızca açık grup bilgisi, rapor ve engelle. Rozetler V1.
- **Durum ve izin:** Avatar yoksa baş harfler, düzenleme bekliyor/hata, yetki kaybı. Sahip kendi profilini değiştirir, ortak grubun aktif üyesi sınırlı profili görür.
- **Kabul:** Avatar dekoratifse ad iki kez okunmaz. Engellenen veya ortak üyeliği kalkmış profil kişisel istatistik döndürmez.

## 20. Ayarlar · MVP

- **Rota ve içerik:** `/me/settings`. Dil, tema, saat dilimi, hafta başlangıcı, bildirim türleri. Birim tercihi MVP Should.
- **Durum ve izin:** Yerel tema/dil anında, hesap ayarları bekliyor/hata, sistem bildirim izni kapalı açıklaması. Oturum sahibi düzenler.
- **Kabul:** Tema sistem/açık/koyu ve dil TR/EN yeniden başlatmada kalır. Haftanın başlangıcı seçiminde dönem sınırları güncellenir. Sistem izni ve uygulama içi bildirim tercihleri ayrı açıklanır.

## 21. Gizlilik · MVP

- **Rota ve içerik:** `/me/privacy`. Paylaşım özeti, engellenenler, rıza yönetimi, dışa aktar, hesap sil. Kritik işlemler yeniden kimlik doğrulama. Sahip olunan grupta devir/kapatma yönlendirmesi.
- **Durum ve izin:** Dışa aktarma hazırlanıyor/hazır/süresi doldu/hata, doğrulama süresi doldu, silme sürüyor/sonuçlandı, çevrimdışı. Oturum sahibi. Arka arkaya tetiklemelerde aynı işlem izlenir. İmzalı bağlantı yalnızca yetkili kullanıcıya açılır.
- **Kabul:** Silme etkileri ve dışa aktarma süresi okunur. Yıkıcı işlemde açık onay. Ağ kesilip dönünce işlem durumu sunucudan doğrulanır. Eski oturum ve yerel veri silme tamamlanınca açılmaz.

## 22. Grup keşfetme · V2

- **Rota ve içerik:** `/groups/discover`. Arama, kategori, kurallar ve izinli önizleme, katılma. Sonuçlar yalnızca keşfedilebilir gruplar.
- **Durum ve izin:** Yükleniyor, sonuç yok, yaş/politika kısıtı, kaldırılan grup, oran sınırı. V2 moderasyon kapasitesi ve yaş/politika kararları yayın önkoşulu.
- **Kabul:** Arama sonuç sayısı bir kez duyurulur. Özel, engellenmiş veya yayından kaldırılmış gruplar sonuç, önbellek ve paylaşılabilir önizlemede bulunmaz.

## Yardımcı rotalar ve kronoloji

| Aşama | Yardımcı rota veya yüzey | İzin ve kabul |
|---|---|---|
| Discovery | #01, #03, #08, #09 ve #06 tıklanabilir prototip | F1–F4 gözlemi, ilk kayıt medyan hedefi <90 sn, yerel hızlı giriş ≤5 sn |
| PoC | #03, #07, #09, #10 ve asgari #06 | İki hesap ve iki grup, çoklu paylaşım, izin ve idempotent senkron |
| MVP | `/invite/accept`, `/groups/:groupId/trackers/:trackerId/join` | Davet doğrulama, önizlemede kurallar, takip katılımı ve paylaşım varsayılanı. Token yenileme ve limit testi |
| MVP | `/trackers/templates/:templateKey`, `/entries/:entryId/shares` | Şablon önizleme ve kayıt sahibinin paylaşımı geri alma. Açık seçili hedef ve işlem sonucu |
| MVP | `/groups/:groupId/settings`, `/groups/:groupId/members`, `/groups/:groupId/leave` | Yönetim rolü, üye görünürlüğü, devir, katkı tercihi ve yeniden hesaplama |
| MVP | `/report`, `/me/privacy/blocked`, `/me/privacy/delete`, `/me/privacy/export` | Şikâyet bağlamı, engelleme/engel kaldırma, yeniden doğrulama ve iş durumu |
| MVP | `/goals/edit`, `/notifications/permission` | Rol kontrollü hedef düzenleme, izin önbilgisi ve OS istemi yalnızca uygun bağlamda |
| Alpha → Kapalı beta | MVP ekranları ve izin/çevrimdışı akışlar | 2 iOS + 2 Android fiziksel cihaz, F1–F8, TR/EN, açık/koyu, ekran okuyucular. Reaksiyon ayrı beta bayrağı |
| V1 → V2 | #14, #16, #18, #22 ve işaretli genişletmeler | Her kapsam kendi rol/izin, kullanılabilirlik ve mağaza kapılarıyla açılır |

Test sonucu ekran numarası, build, cihaz/OS, tema/dil, yazı ölçeği, ağ durumu, rol, beklenen/gözlenen davranış ve kanıt bağlantısıyla kaydedilir. Yayın için ekran kabul durumlarının yanında izin paketi, çevrimdışı kayıp/mükerrer ve gizlilik uçtan uca testleri ayrı geçitlerdir. [Test stratejisi](../../project-planning/05-development/testing-strategy.md) · [MVP çıkış kapıları](../../project-planning/05-development/mvp-scope.md)

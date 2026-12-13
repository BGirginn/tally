# Product

<!-- impeccable:product-schema 1 -->

## Platform

adaptive

## Users

Ortak hobisi veya hedefi olan arkadaş grupları (YKS çalışma grubu, koşu ekibi, kitap kulübü). Davetle kurulan kapalı grupta herkes kendi kaydını tutar; grup yalnızca izin verilen toplamları, ortak hedefi ve sistemin ürettiği olayları görür. Ham veri sahibinde kalır.

Birincil erken kullanıcı kitlesi Türkiye'deki öğrenciler, sınav/ders çalışma grupları ve hobi ekipleri (TR/EN çift dilli destek).

## Product Purpose

Farklı aktiviteleri (ders, soru sayısı, koşu, okuma, dil, su vb.) tek bir yerde takip etmek ve aynı kaydı kendi kontrolüyle birden fazla kapalı arkadaş grubuna yansıtmak. Başarı ölçütü: grupların haftalarca kayıt tutmayı sürdürmesi; kapalı beta ve public beta için 4. hafta grup retention'ı >= %50 [K, eşik tartışılabilir].

## Positioning

- **Ham veri sahibinde kalır:** Grup yalnızca üyenin açıkça izin verdiği metrik projeksiyonlarını görür; liderlik tablosu varsayılan olarak kapalıdır ve grup kurulumunda "yarışma yok, yalnızca toplam" seçilebilir.
- **Baskısız motivasyon:** Seri kırılması akışa yayınlanmaz; serbest metin yorum yerine sabit emoji reaksiyonları ve sistem üretimli kilometre taşı olayları kullanılır.
- **Hassas sınıf sınırı:** Kilo, uyku, beslenme ve sağlık verileri varsayılan özeldir; grup akışına, sıralamaya ve paylaşılabilir dış kartlara hiçbir zaman çıkmaz.
- **Tek giriş, çoklu yansıma:** Kullanıcı bir kaydı kendi cihazına yazar, izin verdiği gruplara `entry_shares` ile bağlar; ayrıldığında katkılar varsayılan olarak çekilir.

## Operating Context

- Tek elle mobilde hızlı kayıt (hedef <= 5 saniye), odak zamanlayıcısı (kronometre / Pomodoro, kilit ekranı ve iOS Dynamic Island ile) ve akşam/haftalık grup özeti kontrolü.
- Dershane/kütüphane/gece ders çalışma ortamları, sabah-akşam koşu antrenmanları ve kitap kulübü haftalık buluşmaları.
- Çevrimdışı çalışma (kütüphane bodrumu, metro, uçak modu) sırasında kayıt ve düzenleme kesintisiz devam eder; ağ gelince otomatik senkronize olur.

## Capabilities and Constraints

- **Offline-first mimari:** Yerel Drift SQLite + aynı transaction içinde outbox; Supabase/PostgreSQL (EU bölgesi) + RLS; base revision + CAS çakışma yönetimi ve remove-wins tombstone.
- **10 metrik tipi:** `duration`, `counter`, `distance`, `mass`, `energy`, `boolean`, `category`, `number`, `text`, `datetime`. Toplanamaz veya hassas metrikler grup toplamına/sıralamaya sokulmaz.
- **Hedef motoru:** Hedefsiz kullanım (varsayılan), günlük/haftalık/aylık/serbest dönem hedefleri (`>=`, `<=`, aralık, `=`), sıklık hedefleri ve ortak grup toplam hedefi; ilerleme her zaman kayıttan hesaplanır, boş veri sıfır değildir.
- **Odak ve hızlı yüzeyler:** Başlangıç zaman damgasına dayalı arka plan zamanlayıcısı (Live Activity / Dynamic Island ve kalıcı bildirim), konu etiketi ("Fizik"), kayıt kaynağı rozeti ("Zamanlayıcıdan" / "elle girildi").
- **Grup dinamiği:** 4 haftalık sezonlar, sistem üretimli akış (`entry_shared`, `streak_milestone` 7/30/100/365, `group_goal_completed`), sabit emoji reaksiyonları, günlük sınırlı nazik dürtme ve haftalık grup özeti.
- **Dış paylaşım ve şablonlar:** Cihazda PNG olarak üretilen, zorunlu önizlemeli paylaşım kartları (hassas sınıfta gizli, 3 ayrı rıza) ve metrik tanımlı şablon paylaşma kodu.
- **Platform ve yayın:** Flutter tek kod tabanı üzerinden adaptive iOS + Android (`ios` kalitesi öncelikli, Android `--flavor dev/staging/prod`).
- **Gelir modeli:** Freemium, reklam yok, çekirdek sosyal deneyim ücretsiz (D-017); hesap silme ve JSON/CSV dışa aktarma hiçbir zaman ödeme duvarına girmez.
- **Açık kararlar:** Ürün adı/marka/alan adı (Q-06), <18 yaş ve KVKK hukuk onayı (Q-05), fiyatlandırma ve abonelik basamakları (Q-11).

## Brand Commitments

- "Tally" geçici addır (D-001); henüz sabitlenmiş bir logo, marka rengi veya tipografi taahhüdü yoktur.
- Sadelik, gizlilik şeffaflığı ve baskısız arkadaş dayanışması korunur; reklam veya yapay "growth dark pattern" kullanılmaz.

## Evidence on Hand

- Üretim kodu ve testler dışında gerçek kullanıcı verisi, kullanıcı yorumu veya fiyat/dönüşüm ölçümü yoktur.
- Tasarım ve prototip örneklerinde kullanılacak grup, üye ve süre verilerinin tümü açıkça **sentetik demo verisi** olarak etiketlenmelidir; gerçek kullanıcı sayısı, fiyat veya mağaza değerlendirmesi uydurulmaz.

## Product Principles

1. Kayıt girmek 5 saniyeden kısa sürer; boş gün ile sıfır değer asla karıştırılmaz.
2. Rekabet ve sıralama her zaman isteğe bağlıdır; seri bozulması cezalandırılmaz.
3. Hassas sağlık/kilo/beslenme verisi kesinlikle kişisel alanda kalır.
4. Platformuna sadık kal: iOS'ta iOS hissi, Android'de Material 3 hissi korunur.
5. İnternet olmadan da bütün çekirdek takip ve okuma akışları çalışır.

## Accessibility & Inclusion

- TR + EN tam yerelleştirme (RTL kapsam dışı).
- Açık ve koyu görünüm tam desteği; her metin/arka plan çiftinde WCAG AA >= 4.5:1 ve büyük metin/ikonlarda >= 3:1 kontrast.
- %200 dinamik yazı ölçeğinde taşmasız reflow, grafikler için erişilebilir veri tablosu alternatifi, iOS >= 44×44pt ve Android >= 48×48dp dokunma alanı, en az iki ekran okuyucu senaryosu doğrulaması.

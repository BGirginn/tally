# Rakip Analizi

**Erişim tarihi:** 2026-12-09. **Doğrulanan** satırlar App Store/ürün sayfası alıntılarına dayanır (`sources.md`). Doğrulanmayan rakipler "[?]" ve görev olarak listelenmiştir.

## A. Doğrudan rakipler (bu oturumda doğrulandı [D])
| Uygulama | Özel metrik/birim | Hedef esnekliği | Grup / sosyal | Fiyat/limit | Zayıf yön (kullanıcı yorumu/ürün metni) |
|---|---|---|---|---|---|
| **HabitFriend** (Wolf Mobile) | yes/no, miktar, süre, özel birim | en az / en çok / tam / aralık / daha büyük | Arkadaş ekleme, grup alışkanlık, aktivite akışı, özel/herkese açık paylaşım | Listede belirtilmedi [?] | Küçük kullanıcı tabanı (Product Hunt'ta 14 takipçi) |
| **Goalify** | **özel birim**, sayfa vb. | Hedef; görevler | Yorum, liderlik tablosu, accountability group | Ücretsiz: **3 hedef + 1 grup**, sonrası abonelik | Bir yorum: "güzel ama kullanımı zor" |
| **Habit Huddle** | özel metrikler, "floor & ceiling" | Taban/tavan hedef | Özel huddle, **sezonluk sıfırlanan liderlik tablosu**, 30/90/365 gün analiz | Ücretsiz + IAP | Yeni, iPad uyumlu (iPhone değil olabilir) [?] |
| **DayTrace** | sayaç, zamanlayıcı | Teslim tarihi, hedef | 10 arkadaşa kadar paylaşım, liderlik tablosu, işbirlikçi log | Ücretsiz/IAP [?] | 6 dil; gizlilik vurgusu |
| **Zenith** | sıklık özelleştirme | Kota | 3 mod: solo / bağımsız paylaşım (biri kaçırırsa grup streak sıfırlanır) / tam ortak | Ücretsiz + IAP | Sert grup-streak kuralı baskı yaratabilir [Ç] |
| **HabitSwipe** | basit | Alışkanlık + hedef | 1–20 yakın arkadaş, **liderlik tablosu yok**, uçtan uca şifreli | Ücretsiz/IAP | Ölçüm esnekliği düşük |
| **Habit Tracker (Davetech)** | özel birimler (saat, kalori, km…) | Çeşitli sıklık | Grup alışkanlıkları, raporlar | Ücretsiz + IAP | Ürün sayfasında "15M+ kullanıcı" iddiası (kendi beyanı) |

**Sonuç [D/Ç]:** *Özel birim + esnek hedef + grup + liderlik tablosu* kombinasyonu en az 2–3 uygulamada (HabitFriend, Goalify, Habit Huddle) zaten var. Tally "benzersiz" değildir. Farklılaşma bölümü: `product-vision.md` H1–H4 ve **çoklu-grup paylaşım kontrolü**, **tipli birimler + toplama semantiği**, **hassas alan korumaları** — bu üçünün rakiplerde varlığı doğrulanmadı [?].

## B. Dolaylı / referans rakipler (bu oturumda **doğrulanmadı** [?])
| Uygulama | Beklenen rol | Yapılacak araştırma |
|---|---|---|
| Strava | Koşu/bisiklet sosyal standardı; API'si sosyal paylaşıma kapalı [D, bkz. integration-research] | Fiyat, kulüp özellikleri, yorumlar |
| MyFitnessPal | Beslenme | Fiyat, besin DB API |
| Habitica | Oyunlaştırılmış alışkanlık + parti | Fiyat, grup mekanikleri |
| HabitShare, Habitify, Loop, Streaks | Alışkanlık | Özellik/fiyat |
| Forest, Study Together | Odak / çalışma toplulukları (Segment A'nın doğrudan alternatifi) | **Öncelik yüksek** |
| Notion | Esnek DB; ağır kurulum | Şablon galerileri |
| Hevy | Kuvvet antrenmanı sosyali | Fiyat, sosyal |

## Karşılaştırma matrisi (doğrulanmış sütunlar)
| Özellik | HabitFriend | Goalify | Habit Huddle | DayTrace | Tally (plan) |
|---|---|---|---|---|---|
| Özel birim | ✓ | ✓ | ✓ | ~ | ✓ (tipli + toplama semantiği) |
| Hedefsiz takip | ? | ? | ? | ✓ (log) | ✓ (birinci sınıf) |
| Esnek hedef | ✓ | ✓ | ✓ | ✓ | ✓ |
| Grup | ✓ | ✓ (limitli) | ✓ | ✓ (10 kişi) | ✓ |
| Liderlik tablosu | ? | ✓ | ✓ | ✓ | ✓ (opsiyonel) |
| Aynı kaydı çoklu gruba yansıtma | ? | ? | ? | ? | ✓ (hipotez) |
| Harici sağlık entegrasyonu | ? | ? | ? | ? | V1x |
| Türkçe | ? | ? | ? | ✗ (6 dil, TR yok) | ✓ |

## Pazar boşluğu sonucu
Boşluk "özellik" değil **bileşim + yerelleştirme + güven/gizlilik duruşu**. MVP'nin görevi bu bileşimin tutunduğunu (grup retention) kanıtlamak.

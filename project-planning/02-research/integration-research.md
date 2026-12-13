# Entegrasyon Araştırması

**Erişim tarihi:** 2026-12-09. Kural: *teknik olarak veri alınabilmesi ≠ sosyal/ticari kullanım izni.* Doğrulanmamış hiçbir entegrasyon kesin özellik değildir.

## Özet karar tablosu
| Servis | Durum | Sosyal gösterim / liderlik | Karar |
|---|---|---|---|
| **Strava** | API var, 1 Haz 2026'dan itibaren ücretli/sınırlı | **Hayır** (yalnızca o kullanıcıya) [D] | Sosyal yüzeylerden çıkarıldı; V2'de yalnızca kişisel görünüm, yazılı onay gerekebilir |
| **Apple HealthKit** | Cihaz içi API | İzinle üçüncü kişiye açıklama mümkün; reklam/data-mining yasak, iCloud'a sağlık verisi saklama yasak [D, ikincil kaynak] | V1x, kullanıcı onaylı paylaşım, App Review riski kayıtlı |
| **Android Health Connect** | Cihaz içi API | Play "Health apps" beyanı + gizlilik politikası + kullanım gerekçesi zorunlu [D] | V1x |
| **Garmin Connect** | İşletmelere onaylı program; başvurular 21 Eki 2026'da yeniden açıldı [D, ikincil] | Sözleşme "yalnızca dahili iş amaçları / görüntüleme" dilini içeriyor [D, parça] → **sosyal kullanım için yazılı izin gerekli** | V2, ticari başvuru sonrası |
| **Fitbit** | Fitbit Web API kapatılıyor/kapatıldı → **Google Health API** [D] | Scope'lar "Restricted", güvenlik incelemesi [D] | V2 |
| Samsung Health | Doğrulanmadı [?] | — | Health Connect üzerinden dolaylı gelebilir [Ç, doğrulanmadı] |
| Google/Apple Calendar | Doğrulanmadı [?] | — | V2 |
| GitHub | Doğrulanmadı [?] | — | V2 aday (Segment dışı) |
| Besin DB'leri | Doğrulanmadı [?] | — | V2; beslenme sıralaması zaten yok (D-010) |

## Strava (detay) [D]
- **API Sözleşmesi (2026, geçerlilik 1 Haz 2026):** Bir kullanıcının sağladığı Strava verisi yalnızca **o kullanıcıya** gösterilebilir; başka kullanıcılarla ilgili veri, Strava'da herkese açık olsa bile gösterilemez/ifşa edilemez. Üye-üye paylaşım açık rıza olmadan yasak.
- **API Politikası:** Veri önbelleği en fazla 7 gün; diğer müşteri verisiyle birleştirme yasak (§5.4); AI/ML kullanımı yasak; aracı/aggregator yasak (§5.16). Politikanın §6.1'indeki "9.999 sporcu altı" istisnası belirsiz; **sözleşme çelişkide üstün** (ikincil kaynak yorumu) → Strava'dan yazılı netlik alınmadan güvenilmez.
- **Kapasite/ücret:** Yeni Standard geliştiriciler için abonelik zorunlu (1 Haz 2026), mevcutlar için 30 Haz 2026; onaysız ~10 sporcu sınırı; kendi hizmet yükseltmesiyle 400 istek/15 dk, 4.000/gün (ikincil kaynak) → ölçeklenemez.
- **1 Eyl 2026:** Club Activities/Members/Admins endpoint'leri kaldırıldı (ikincil kaynak) → "koşu kulübü verisi Strava'dan" senaryosu teknik olarak da kapalı.
- **Sonuç:** "Grup liderlik tablosu + Strava" **uygulanamaz**. Alternatif: kullanıcı kendi cihazından HealthKit/Health Connect ile aktarır (Strava'dan değil).
- **Kaynak sınırı:** Birincil metin `strava.com/legal/api` arama özetlerinden okundu; geliştirmeye başlamadan önce tam metin avukatla gözden geçirilmeli.

## Apple HealthKit [D, ikincil kaynaklar; birincil sayfa tam okunmadı]
- Guideline 5.1.3(i): sağlık/fitness verisi reklam, pazarlama, "use-based data mining" için kullanılamaz/üçüncü kişiye ifşa edilemez; **sağlık yönetimini iyileştirme veya araştırma amacıyla ve izinle** mümkün.
- 5.1.3(ii): kişisel sağlık bilgisini **iCloud'da saklama yasak** (CloudKit kullanma).
- Uygulama gizlilik beyanı (App Privacy) zorunlu.
- **Çıkarım [Ç]:** Üyenin kendi HealthKit verisini kendi seçimiyle bir gruba göstermesi izinle mümkün görünüyor, ancak "grup üyelerine ifşa = üçüncü kişiye açıklama" yorumu App Review'da riskli → V1x'ten önce Apple'a ön soru (App Review iletişim) + TestFlight incelemesi.

## Android Health Connect [D]
- Play Console "Health apps" beyanı, her veri tipi için kullanım gerekçesi, Data Safety, Play sayfasında gizlilik politikası (Health Connect'teki ile aynı) zorunlu. Mart 2025'te sağlık kaydı verisi için kurallar sıkılaştırıldı.

## Garmin [D, ikincil]
- Programın 3 kademesi: Personal (yalnızca kendi verin), Business/Starter (sınırlı kapasite, push-only, geçmiş yok), Enterprise (ücret/şartlar özel). Başvurular ~7 ay kapalı kaldı, 21 Eki 2026'da yeniden açıldı; başvuru iş modeli, 12 aylık kullanıcı tahmini, gizlilik politikası ister. Bazı metrikler (ör. ham RR aralığı) için ticari lisans ücreti. Ücretlendirme yayınlanmıyor; mevcut ortaklara ücretler 1 Nis 2027'den başlıyor (ikincil).
- **Çıkarım [Ç]:** Küçük/yeni uygulama için onay belirsiz ve sosyal kullanım izni ayrıca kontrol edilmeli.

## Fitbit → Google Health API [D]
- Fitbit Web API: destek sonu 30 Eyl 2026; kapanış 2 Kas 2026 (bazı sayfa sürümlerinde 30 Eki — **tutarsız, resmî sayfadan teyit**). Yeni API Google OAuth 2.0, webhooks; **tüm scope'lar Restricted → gizlilik ve güvenlik incelemesi**.

## Adapter mimarisi ve ortak kurallar
Bkz. `04-architecture/integration-architecture.md`. Her entegrasyon için **Entegrasyon Kimlik Kartı** zorunlu: kaynak, izinli kullanım (kişisel/grup/liderlik), saklama süresi, silme yükümlülüğü, rate limit, başvuru süreci, sürdürülebilirlik riski. Kart tamamlanmadan entegrasyon backlog'a "Ready" olarak girmez.

# Yayın geçitleri ve kontrol listesi

**2026-12-12 · Plan ve Geçit Kontrolü.** Her geçit için platform, uygulama build numarası, Git commit veya kaynak hash’i, DB migration/contract sürümü, test cihazı/OS, tarih, sonuç ve yetkili sahibi kaydet. Kanıtı olmayan, başarısız ya da açık yüksek riskli kriter geçilmez. Güncel A/B/C iş kalemleri [canlı eksik listesinde](missing-items-checklist.md), [birincil ürün çıkış kriterleri](../../project-planning/05-development/mvp-scope.md) ve [yol haritası](../../project-planning/05-development/development-roadmap.md) belgelerindedir.

## Aşama geçitleri

| Geçit | Ön koşullar ve çıkış kriterleri | Kanıt ve onay |
|---|---|---|
| Discovery → PoC | H1–H4 için 10–15 görüşme, en az 10 değerlendirilebilir cevap ve ≥6 davet niyeti; ilk segment, ülke, çalışma kapasitesi, teknoloji ve maliyet çerçevesi açık; hukuk/yaş kararının sahibi var. | Sahip görüşme notları ve devam/pivot kararı. Başlamayı engellemeyen boşluklar owner ve tarih ile kayda geçer. |
| PoC → MVP | İki kullanıcı, iki grup, bir şablon, bir kayıt→iki grup, her gruba ayrı izin; iptal/replay testleri. Sentetik gerçek cihaz akışında yerel kayıt <300 ms hedefi, unsigned smoke iki platformda. | Sözleşme/pgTAP sonuçları, yeniden başlatma ve permission videosu, süre ölçümü. Kullanıcı/DB onayı, açık P0=0. |
| Internal Alpha | Must akışları, Auth, haklar, engelle/şikâyet, modül flag’leri ve sentetik org onayı. İmzalı TestFlight internal/Play internal aday. 5–10 testçi; ≥200 oturumda crash-free session ≥%99, kritik hata 0. | Crash raporu, test cihazı, limitli dağıtım, 2 iOS + 2 Android offline kayıt senaryosu. Binary ve test artifact aynı commit/contract. Platform sahibi. |
| Closed Beta | Alfa geçti. Ülke/yaş bilgilendirmesi ve moderasyon erişilebilir. 3 pilot, 30–60 katılımcı hedefi. Üye haftalık aktivitesi ≥1 kabul edilmiş kayıt. 4. hafta grup retention ≥%50 [H]. Takip grupları düzenli geri bildirim verir. | Cohort sorgusunun tanımı, 4 haftalık rapor, crash trendi, davet ve yetki sızıntısı kontrolleri. Uygun yeni Play kişisel hesaplarda ayrı mağaza kuralı ≥12 kesintisiz katılımcı ve ≥14 gün. Sahip ve hukuk. |
| Public Beta | İsteğe bağlı daha geniş kanal. Closed Beta kriteri, destek SLA, yük/egress bütçesi ve mağaza ön koşulu geçilmiş. P0=0, yüksek açık güvenlik riski yok. | Doğrulanmış kısıtlı mağaza review, ASO/erişilebilirlik materyali, geçiş tetikleyicileri ve geri çağırma provası. |
| V1.0 Production | Orijinal V1 kapısındaki tam kapsam, genişletilmiş hedef ve istatistik, gerekli moderasyon yetkisi; kapsamdan ayrılma varsa yazılı karar. Alpha/Beta kriteri, signed aynı artefakt, dış denetim, onaylı compliance, RPO/RTO, staging migration uyumu/restore ve 7 günlük gözlem düzeni. | Release checklist, iki mağaza kararı, % gelişmiş dağıtım planı, test kanıtı; ürün, teknik ve yayın sahibi. Kurallar ve aşamalı dağıtım [Play](https://support.google.com/googleplay/android-developer/answer/6346149) ve [Apple](https://developer.apple.com/help/app-store-connect/update-your-app/release-a-version-update-in-phases/). |
| V1.x / V2 özellik açılışı | Önceki kapılar, adapter testleri ve provider-purpose izinleri. Sağlık/entegrasyon ayrı mağaza beyanı ve flag, açık topluluk ayrı moderation/scale go/no-go. | Sözleşme/SDK izin kaydı, revocation ve negative policy fixtures, bu açılışa ait release imzası. |

**Retention ölçümü.** Başlangıç cohort'u pilotta başlangıç haftası sonundaki onaylı gerçek üyeler. Üye silinirse kişi düzeyinde kayıt saklama/anonimleşme kuralı uygulanır, grup metrikleri yalnız güvenli toplulaştırmayla kalır. Her grubun week-4 aktif oranı ve ağırlıksız ortalaması, cohort boyutu ve üç grubun değerleri rapora girer. %50 hedefinin grup başına mı ortalama mı olduğuna ürün sahibi test başlamadan karar verir. Öneri üç grubun en az ikisinde ≥%50, ayrıca ortalama ≥%50. İlk plan değişmiş sayılmaz, yapay testçi/tekrar yazma numerator değildir.

**p95 ölçümü.** Gerçek release-mode cihazda press→Drift commit sonucu kullanıcıya görünene kadar, soğuk ve sıcak ayrımı. ≥100 kayıt/cihaz, veri boyutları ve cihaz/OS loglanır. Şebeke süresi hariç, ağ isteği UI’ı bloklamaz. Hedef p95 <300 ms. Dört cihazın sonuçları ayrı gösterilir. Aynı cihazlarda 100 offline kayıt, 2. cihaz eşzamanlı düzenleme/silme, force-stop, uçak modu ve erişim iptali. Sync sonunda sunucu ve yerel kayıt ID kümeleri karşılaştırılır.

## Yayın öncesi kontrol listesi

### Ürün ve istemci

- [ ] [Gereksinim matrisi](../requirement-traceability.md) güncel, aşama uyumu ve onaylı istisnalar kaydedildi. Beta/Production app kimliği ve bağlantı rotaları kilitli.
- [ ] Auth (Apple/Google/OTP), onboarding ve profil; 8 seed, custom multi-metric, hedefsiz/günlük hedef, kayıt düzenle/sil, geri tarih ve kronometre; min hedef ve grup hedefi çalışıyor.
- [ ] En az iki grup için kaydı bir kez oluşturup izinli ölçümleri paylaşma, iptal, yeniden davet, rol, engel, silme, report ve opt-out test edildi.
- [ ] EN ve TR, dark/light, ekran okuyucu, dinamik yazı, klavye, AA ve hassas içerik erişimi manuel ve otomatik geçer. Uygulamada destek/geri bildirim bulunur.
- [ ] Slow/offline/expired-auth/degraded senaryolarında kullanıcı taslağı veya geçerli kayıt kaybolmaz. Login olmadan gizli veri/üyelik projection okunamaz.
- [ ] Bir önceki uygulamadan kaynak veriyle upgrade, kimlik ekleme, oturum/change-account sırasında izolasyon, cihaz yeniden başlatma ve eski tema/locale beklenen sonucu verir.

### Veri, güvenlik, kalite

- [ ] RLS matrisi tenant/rol/üyelik/izin/opt-out, ban/block/delete/expiry dahil **%100** ve açık sızıntı **0**. App binary’de service role, keystore ve production secret yok.
- [ ] Bounded sync/receipt/cursor, 409/delete wins, pull snapshot + tenant revocation, dedupe ve geçmiş değişiklik testleri geçer.
- [ ] Aynı yükte PostgreSQL ve Drift sonuçları sözleşme fixture’larına uyar; epoch/allowlist/source policy test edilir. Yük raporu, disk/WAL, sorgu p95, connection ve egress bütçesi bilinir.
- [ ] N/N-1/N-2 schema uyumu, expand/backfill/contract ayrımı, rollup catch-up, istatistik yeniden hesaplama ve downgrade etkisi raporlanır.
- [ ] Korumalı prod yedek ve izole restore, Storage (dosya) ayrımı, deletion ledger replay, secrets rotation ve outage/tabletop koşuldu. Minimum veri saklama ve RPO/RTO onaylandı.
- [ ] Crash, analitik, logging, Push ve Zendesk/e-posta gibi destek yüzeyleri PII payload scrub ile kontrol edildi. Yardımcı araçlar gerekli DPA/aktarımı karşılıyor.
- [ ] Domain kapsam hedefi ≥%85. Bağımlılık/lisans/SBOM taramaları ve yüksek bulgular kapanmış. Harici izin incelemesi ve V1 pentest çıktılarını sahibi imzaladı.

### Platformlar, uyum ve operasyon

- [ ] Xcode Runner ve Android Studio Flutter/Gradle debug çalıştırmaları; 2 gerçek iOS + 2 Android, uygulama içi Flutter integration ve signed build doğrulandı.
- [ ] Xcode takım/profil/kimlik ve iOS version/build, Gradle keystore/fingerprint/versionCode, mağaza mağaza App ID ve app links eşleşiyor. Imzasız release artifact yüklemeye girmez.
- [ ] Uygulanabilir Apple/Google hedef SDK gereksinimi, privacy manifest, SDK bildirimi ve Android deklarasyonları yayın gününde doğrulanır. 2026-12-10 referansı: yeni Play mobil uygulama ve güncellemesi API 36+, Apple Nisan 2027’den itibaren iOS 27 SDK ve iOS 15+ deployment target istiyor. [Google Play hedef API](https://support.google.com/googleplay/android-developer/answer/11926878) · [Apple gönderim gereksinimleri](https://developer.apple.com/app-store/submitting/)
- [ ] Gizlilik/aydınlatma/kullanım metni yayındaki gerçek davranışa uyuyor. Veri sorumlusu, irtibat, kullanım bölgeleri, veri aktarımları, yaş, consent ve retention onayı var.
- [ ] Apple App Privacy, Play Data Safety ve hesap silme web URL’si ile uygulama içi silme aynı gerçek davranışı açıklar. Health deklarasyonları yalnız ilgili sürüm için. Reviewer erişimi izole.
- [ ] TestFlight/Play test ve yayın uygunluğu, hesap/mağaza sözleşmesi, görseller, ikon, TR/EN metadata, yaş derecelendirmesi ve destek sayfası hazır.
- [ ] Yayın owner'ı, destek/moderasyon nöbeti, geri alma ve kill flag yetkisi tanımlandı. Açık P0/politika gate kalmadı. Public onayı ayrıca alındı.

## Açılış ve durdurma

1. Aynı imzalı binary’yi önce kısıtlı grupta gözle, üretimde yeni binary/daha geniş izin için ayrı gate aç.
2. İlk yayında platformun izin verdiği kontrollü seçenekleri kullan. Play staged rollout ve Apple phased release uygulama güncellemeleri içindir. Play güncellemesinde öneri %10→%50→%100, her adımda ≥24 saat ve yeterli örnek. İlk sürümde mağazaların test kanalları ve uygulama içi erişim bayraklarıyla kısıtlı yayın yapılır. Manuel güncelleme kitlesi yüzünden eski istemci desteği her durumda gerekiyor.
3. Hemen durdurma sinyalleri, yetki sızıntısı, silinen verinin geri gelmesi, görülen veri kaybı, zorunlu işlemin kapanması, hata oranı alarmları ve iki platformun dengesiz performansı. Owner yeni rollout’u durdurur ve problemli yeteneği sunucu tarafında koruyucu flag ile kapatır.
4. Lokal kayıt/okuma çalışmaya devam eder. Uyumlu ileri düzeltme önceliği. Sıradan mobile rollback, kullanıcı cihazından sürümü geri alamaz ve DB down migration otomatik uygulanmaz. Store sürümü değişikliği review süresine tabi.
5. 24 saat ve 7 gün sonunda olay, maliyet, müşteri iletişimi ve güncellenen runbook/izlenebilirlik kaydı.

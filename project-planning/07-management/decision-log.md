# Karar Günlüğü

Durum: **Önerildi** (kullanıcı onayı bekliyor) / Kabul / Reddedildi.
| ID | Karar | Gerekçe | Alternatifler | Durum |
|---|---|---|---|---|
| D-001 | Geçici ad: **Tally** | Kısa, "sayma" çağrışımı | — | Önerildi |
| D-002 | **Flutter** | Tek kod tabanı, hız, test edilebilirlik | RN/Expo, Native | Önerildi |
| D-003 | **Supabase (PostgreSQL), EU** | SQL toplama, RLS, düşük lock-in, öngörülebilir maliyet [D] | Firebase, özel backend | Önerildi |
| D-004 | Hibrit veri modeli: tipli `entry_values` + rollup | Bütünlük + performans + esneklik dengesi | Saf JSONB, klasik EAV, tracker başına tablo | Önerildi |
| D-005 | Offline-first: Drift + outbox, kayıt bazlı sürümleme | Tek yazarlı kayıtlar; basitlik | PowerSync/Electric, Firestore | Önerildi (TD-3 ile yeniden değerlendirilecek) |
| D-006 | MVP'de harici entegrasyon yok; ilk entegrasyon HealthKit/Health Connect (V1x) | Politika belirsizlikleri [D]; çekirdek değeri doğrula | Strava/Garmin ilk | Önerildi |
| D-007 | Strava sosyal yüzeylerde kullanılmaz | API Sözleşmesi: veri yalnızca ilgili kullanıcıya [D] | Yazılı izin alma (belirsiz) | Önerildi |
| D-008 | Kendi GPS kayıt motoru ertelendi (V2 değerlendirme) | Maliyet, arka plan/pil, mağaza incelemesi; Health API'ler yeterli olabilir | MVP'de GPS | Önerildi |
| D-009 | Hedef motoru ayrı; ilerleme hesaplanır, saklanmaz | Mantıksal ayrım (FR-G6), tutarlılık | Hedef durumunu kayıtta saklamak | Önerildi |
| D-010 | Hassas sınıf (beslenme/kilo/uyku/sağlık) özel ve sıralama dışı | KVKK özel nitelikli veri [D]; zararlı rekabet | Opsiyonel sıralama | Önerildi |
| D-011 | Herkese açık topluluk V2 | Moderasyon ve mağaza riski | MVP'de açık gruplar | Önerildi |
| D-012 | Modüler monolit; mikroservis yok | Tek geliştirici | Mikroservis | Önerildi |
| D-013 | Kanonik birim depolama | Dönüşüm hataları ve toplama tutarlılığı | Kullanıcı biriminde saklama | Önerildi |
| D-014 | Kayıt bir kez yazılır, `entry_shares` ile bağlanır; ayrılınca varsayılan `remove` | Çift giriş yok, tek doğruluk, kullanıcı kontrolü | Gruba kopyalama | Önerildi |
| D-015 | Güven seviyeleri (T1–T4); karışık kaynak şeffaf gösterilir | Adil sıralama | Gizli ağırlıklandırma | Önerildi |
| D-016 | Giriş: Apple, Google, e-posta OTP; hesap silme uygulama içi | Mağaza ve kullanıcı beklentisi | Şifre | Önerildi |
| D-017 | Freemium; sosyal çekirdek ücretsiz; reklam yok | Büyüme + Apple 5.1.3 | Katı paywall, reklam | Önerildi |
| D-018 | MVP hedef kitle kaması: sınav/ders çalışma + arkadaş grupları | Entegrasyon gerektirmez, TR'de erişilebilir | Koşu toplulukları önce | Önerildi |

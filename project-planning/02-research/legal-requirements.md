# Yasal ve Politika Gereksinimleri

**Uyarı:** Bu doküman hukuki görüş değildir; yayın öncesi KVKK/GDPR konusunda uzman avukat incelemesi gerekir (`open-questions.md` Q-05).

## KVKK (6698) [D]
- Sağlık verisi **özel nitelikli kişisel veri**; işlenmesi kural olarak yasak, Kanun m.6'daki şartlardan biri varsa mümkün.
- **7499 sayılı Kanun (RG 12.03.2024)** m.6'yı değiştirdi: sağlık/cinsel hayat verisinin ayrı rejimi kalktı, tüm özel nitelikli veriler aynı genişletilmiş şartlara bağlı; **açık rıza ile diğer işleme şartları arasında hiyerarşi yok**; açık rıza olsa bile m.4 genel ilkeleri (ölçülülük, amaçla bağlantı) geçerli; veri sorumlusu Kurul'un belirlediği yeterli önlemleri almalı.
- **m.9 (yurt dışı aktarım):** kademeli sistem (yeterlilik kararı → uygun güvenceler → istisnai haller). Yurt dışındaki bulutta saklama da aktarım sayılır [D, ikincil]. Supabase/EU bölgesi kullanımı **aktarım analizi** gerektirir (standart sözleşme vb. [?] — avukat).
- Aydınlatma metni, açık rıza (gerekiyorsa ayrı ve granüler), ilgili kişi hakları, saklama-imha politikası, VERBİS yükümlülüğü eşikleri [?] doğrulanmadı.
- **Ürün sonucu:** Varsayılan = sağlık sınıfı tracker'lar özel; sağlık verisi toplama yalnızca açık, ayrı onayla; veri minimizasyonu; **MVP'de cihaz sağlık verisi yok** (riski V1x'e erteler).

## GDPR [?]
Doğrulanmadı. Planlanan ilkeler: Art.9 özel kategori için açık rıza, DPIA, silme/taşınabilirlik hakkı, EU temsilcisi gereksinimi değerlendirmesi, DPA (Supabase ile). Avukat/ resmi kaynak teyidi gerekli.

## Apple App Store [D parça / ? parça]
- 5.1.3 (sağlık): yukarıda `integration-research.md`.
- Hesap silme uygulama içinden başlatılabilmeli **[?]**, UGC uygulamaları için raporlama/engelleme/filtre **[?]** (eğitim bilgisi; teyit gerekli — grup içi yorum/feed UGC sayılır).
- Gizlilik "nutrition label" beyanı [D].

## Google Play [D parça]
- Health apps declaration + Data Safety + gizlilik politikası (sağlık/Health Connect kullanılacaksa) [D]. MVP Health Connect kullanmayacağı için beyan minimal; yine de konum/sağlık benzeri kullanıcı girdili veri Data Safety'ye yansır.

## Gereksinim → tasarım eşlemesi
| Gereksinim | Uygulama |
|---|---|
| Veri sahipliği | Kayıt `user_id`'ye ait; paylaşım `entry_shares` ile; silme cascade |
| Hesap silme | `delete_account` RPC: kayıtlar, paylaşımlar, profil, depolama; 30 gün yedek penceresi bilgilendirmesi |
| Dışa aktarma | `export_data` → JSON/CSV, Storage'da imzalı URL, 24 saat |
| Ölçüm bazlı gizlilik | `metrics.visibility` + tracker `privacy_class` (normal/sensitive) |
| Konum | MVP'de konum toplanmaz (GPS yok); etkinlik konumu serbest metin |
| Engelle/şikâyet | `blocks`, `reports`; admin paneli V1 |
| Saklama-imha | Silinen kayıtlar tombstone 30 gün sonra fiziksel silme; log 90 gün |

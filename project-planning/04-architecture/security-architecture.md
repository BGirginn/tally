# Güvenlik Mimarisi

## Tehdit modeli (özet)
| Tehdit | Etki | Kontrol |
|---|---|---|
| Gruplar arası veri sızıntısı | KVKK ihlali, güven kaybı | RLS + helper fonksiyonlar + **permission test paketi (release engelleyici)** |
| İstemci anahtarı sızması | Veri erişimi | Yalnızca anon anahtar; servis anahtarı yalnız Edge/CI |
| Davet linki kötüye kullanımı | Yetkisiz katılım | Hash'li token, TTL, max_uses, iptal |
| Hile (uydurma veri) | Adaletsiz sıralama | Güven seviyeleri, makul üst sınır, düzenleme bayrağı, rapor |
| Hesap ele geçirme | Veri | Apple/Google/OTP, kritik işlemde yeniden doğrulama |
| Taciz/spam | Kullanıcı zararı | Engelle, şikâyet, davet limiti |
| Sağlık verisi ifşası | Hukuki risk | Varsayılan özel; sensitive sınıf; entegrasyon izin matrisi |
| Yedek/sızıntı | Veri | Yedek erişimi sınırlı; log'da PII yok |

## Erişim modeli (RLS özeti)
```
-- helper (security definer, search_path sabit)
is_member(group_id, uid)        -> memberships'te aktif
is_admin(group_id, uid)
-- entries
SELECT: user_id = auth.uid()
     OR EXISTS (SELECT 1 FROM entry_shares s JOIN trackers t ON t.id = s.target_tracker_id
                WHERE s.entry_id = entries.id AND is_member(t.group_id, auth.uid())
                  AND NOT is_blocked(...))
INSERT/UPDATE/DELETE: user_id = auth.uid()
-- entry_shares INSERT: entry sahibi AND hedef tracker'ın grubuna üye AND izin matrisi (source/sensitive) uygun
-- group tablolarında yazma: rol bazlı
```
Sensitive tracker'ların kayıtları **hiçbir koşulda** `entry_shares` hedefi olamaz (CHECK + trigger).

## Kimlik doğrulama ve oturum
Supabase Auth (Apple, Google, e-posta OTP). Jeton cihaz keychain/keystore'da (secure storage). Kısa ömürlü JWT + refresh. Çıkışta yerel şifreli DB anahtarını silme seçeneği; yerel Drift DB'si için SQLCipher değerlendirmesi (Beta öncesi karar).

## Şifreleme
Aktarım: TLS. Dinlenme: sağlayıcı disk şifrelemesi [?] doğrulanacak. Entegrasyon token'ları: Vault/KMS benzeri [?]. Uçtan uca şifreleme bu sürümde **yok** (sıralama/toplama sunucuda hesaplandığı için) — bilinçli ödünleşim, gizlilik politikasında açıkça belirtilecek.

## Konum gizliliği
MVP'de konum toplanmıyor. V2 GPS tasarlanırsa: ev/iş çevresi gizleme, varsayılan "yalnız ben", rota paylaşımı ayrı onay.

## Gözlemlenebilirlik ve olay yanıtı
Sentry/Crashlytics (PII yok), DB log (7 gün), güvenlik olay tablosu `audit_log` (giriş, hesap silme, rol değişimi, dışa aktarma). İhlal prosedürü: 72 saat içinde değerlendirme ve bildirim şablonu [?] (KVKK/GDPR süreleri avukatla teyit).

## Güvenlik test planı
RLS politika testleri (pgTAP veya SQL test betikleri) her migrasyonda; fuzz (rastgele kullanıcı/grup matrisi); bağımlılık taraması; 1 harici gözden geçirme (Beta öncesi); sızma testi V1.0 öncesi.

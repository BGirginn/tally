# Kullanıcı Akışları

## F1 — İlk kayıt (hedef: <90 sn ilk girdiye)
```mermaid
flowchart LR
  A[Aç] --> B[Giriş: Apple/Google/OTP] --> C[Ne takip edeceksin? 8 şablon + Boş]
  C --> D[Şablonu onayla: metrikler önizleme] --> E[İlk kaydı gir] --> F[Bugün ekranı + davet öner]
```
Hata: oturum açılamazsa misafir mod **yok** (veri sahipliği); ağ yoksa OTP için tekrar dene mesajı.

## F2 — Hızlı kayıt
```mermaid
flowchart TD
  P[+ dokun] --> Q{Tracker seçili mi?}
  Q -- Son kullanılan --> R[Varsayılan değerlerle form]
  R --> S{Metrik sayısı}
  S -- 1 --> T[Tek alan + Kaydet]
  S -- Çok --> U[Ana metrik + 'daha fazla']
  T --> V[Paylaşım çipleri: gruplar]
  U --> V --> W[Kaydet → yerel DB → senkron kuyruğu]
```
Kronometre: başlat → arka planda sayar → durdur → süre alanı dolu gelir.

## F3 — Aynı kaydı birden çok gruba yansıtma
```mermaid
sequenceDiagram
  participant U as Kullanıcı
  participant App
  participant DB as Yerel DB
  participant SB as Supabase
  U->>App: Kaydet (paylaşım çipleri: Grup A ✓, Grup B ✓)
  App->>DB: entry + entry_shares(A,B) (outbox)
  App->>SB: upsert (idempotent client_id)
  SB-->>App: ack + sunucu zamanı
  Note over SB: RLS: yalnızca A ve B üyeleri görür
```
Sonradan değiştirme: kayıt detayında paylaşım düzenle → `entry_shares` ekle/sil; grup rollup'ları yeniden hesaplanır.

## F4 — Grup kur ve davet et
Gruplar → Yeni → ad/avatar → tracker ekle (şablon) → rekabet aç/kapa → davet linki (7 gün/tek kullanım opsiyonu) → paylaş.

## F5 — Gruba katıl
Link → (giriş) → grup önizleme (kurallar + üye sayısı) → hangi tracker'lara katılacağını seç → paylaşım varsayılanı (yalnız bu gruba / seçerek) → katıl.

## F6 — Gruptan ayrıl
Ayrıl → seçim: "Katkılarım grupta kalsın / kaldırılsın" → onay → rollup yeniden hesap.

## F7 — Hesap silme
Ben → Gizlilik → Hesabı sil → özet (neler silinecek) → yeniden kimlik doğrulama → silme (grup sahibi ise devir/kapatma zorunlu).

## F8 — Çevrimdışı
Kayıt → "bekliyor" simgesi → bağlanınca otomatik; çakışma yoksa sessiz; hata → kayıt başına yeniden dene ve "sorun var" listesi.

# Bilgi Mimarisi ve Navigasyon

## Alt sekme çubuğu (4 sekme + merkez eylem)
| Sekme | İçerik | Gerekçe |
|---|---|---|
| **Bugün** | Bugünün tracker'ları, hızlı giriş, streak, hedef halkaları | Günlük açılış nedeni; 1-dokunuş giriş |
| **Gruplar** | Grup listesi → grup ana sayfası (Akış / Tracker'lar / Sıralama / Üyeler) | Sosyal çekirdek |
| **+ (merkez)** | Hızlı kayıt sayfası (bottom sheet) | Her ekrandan ≤2 dokunuş |
| **İstatistik** | Kişisel analiz, heatmap, hedefler | Geri bakış |
| **Ben** | Profil, entegrasyonlar, gizlilik, ayarlar, bildirimler | Yönetim |

Bildirimler **Bugün** sağ üst zil ikonu; Etkinlikler (V1x) grup içinde bir sekme. "Keşfet" yalnızca V2'de Gruplar içinde.

## Site haritası
```mermaid
flowchart TD
  A[Açılış] --> B{Oturum?}
  B -- Hayır --> ON[Onboarding] --> AUTH[Giriş/Kayıt] --> TPL[Şablon seç]
  B -- Evet --> T[Bugün]
  T --> QE[Hızlı kayıt]
  T --> TD[Tracker detay]
  TD --> GOAL[Hedef düzenle]
  TD --> NT[Yeni tracker]
  G[Gruplar] --> GD[Grup detay]
  GD --> GF[Akış]
  GD --> GT[Grup tracker'ları]
  GD --> GL[Sıralama]
  GD --> GM[Üyeler/Davet]
  GD --> GS[Grup ayarları/Kurallar]
  S[İstatistik] --> SD[Tracker istatistik]
  M[Ben] --> PR[Profil]
  M --> INT[Entegrasyonlar]
  M --> PV[Gizlilik]
  M --> ST[Ayarlar]
  T --> NOTIF[Bildirimler]
```

## İçerik hiyerarşisi kuralları
1. Ana ekranda en fazla 1 birincil eylem (kayıt).
2. Kart yoğunluğunu azalt: liste satırları + ayraç, kutu içinde kutu yok.
3. Her sayısal değer birimiyle ve kaynak etiketiyle (manuel / zamanlayıcı / cihaz).
4. Grup görünümünde "kimin verisi kimde" her zaman açık: üyenin paylaşım rozeti.

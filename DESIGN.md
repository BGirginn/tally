# Tally Tasarım Sistemi — Dark-First Sosyal Akış (v3.0)

**Durum:** Üretim arayüzü v3.0 (Dark-first Lime + Yüzen Cam Tab Bar + 10 Ortak Bileşen + iOS Dynamic Island güncellendi)  
**Mimari Kural:** Yalnızca UI katmanı (`app/lib/core/design/tally_tokens.dart`, `app/lib/core/components/tally_components.dart`, `app/lib/app_theme.dart` ve ekranlar); Drift SQLite, Supabase adaptörleri ve saf Dart domain değişmez.

---

## 1. Öz ve Görsel Dil

- **Karakter:** Dark-first, yüksek enerjili, sosyal medya akışı karakterinde takip deneyimi. Takipler düz liste yerine **Ekip (Crew)** hikâye halkaları, hızlı kayıt satırı ve metrik-odaklı `FeedCard` akışı içinde sunulur.
- **Tek Vurgu Kuralı:** Kategori başına ayrı renk yoktur; tek bir neon-lime vurgu (`#C8F53C`) kullanılır. Yalnızca avatar halkaları ve kullanıcı/grup baş harf diskleri gradient kullanır (`#C8F53C → #2DE2C5` seri halkası ve erişilebilir pastel/canlı çiftler).
- **Sıfır Gömülü Hex / Font / Boşluk Kuralı:** Tüm `Color(0x...)` sabitleri ve metin stilleri yalnızca `lib/core/design/tally_tokens.dart` içindedir (`rg -n "Color\(0x|fontSize:" app/lib/` denetimli).

---

## 2. Renk Tokenları (`TallyTokens` — WCAG AA >= 4.5:1 Doğrulanmış)

> Tüm tokenlar ileride Light modun türetilebilmesi için semantik adlandırılmıştır (`bg`, `surface`, `surface2`, `textPrimary`, `accent`...). Şu an yalnızca Dark-first palet aktiftir.

| Token | Hex / Değer | Kullanım |
|---|---|---|
| `bg` | `#0E0F13` | Ana ekran zemini |
| `surface` | `#171920` | Kart (`AppCard`), bottom sheet yüzeyi |
| `surface2` | `#21242D` | İkincil buton, chip, grafik/heatmap sıfır hücresi |
| `border` | `#FFFFFF` %8 (`0x14FFFFFF`) | Kart ve form kenarlığı (`1px`) |
| `borderGlass` | `#FFFFFF` %16 (`0x29FFFFFF`) | Cam tab bar ve aktif olmayan yüksek kenarlık |
| `tabBarGradTop / Bottom` | `#232630` %95 → `#1A1D24` %95 | `GlassTabBar` blur'suz gradient cam hissi |
| `tabBarBorder` | `#FFFFFF` %12 (`0x1FFFFFFF`) | `GlassTabBar` ince kenarlık |
| `tabActivePillBg` | `#FFFFFF` %10 (`0x1AFFFFFF`) | `52×36` sabit aktif sekme göstergesi |
| `tabBarShadow` | `#000000` %35 (`0x59000000`) | `GlassTabBar` hafif gölge (`0 / 8 / 20`) |
| `fabShadow` | `#C8F53C` %30 (`0x4DC8F53C`) | Ayrık `60×60` `+` FAB gölgesi (`0 / 6 / 14`) |
| `avatarNeutralBg` | `#2A2E39` | `GlassTabBar` profil `28×28` nötr dairesi |
| `glassFallbackSurface` | `#1B1D25` | Yüksek kontrast (`highContrast`) / düşük RAM opak yüzeyi |
| `textPrimary` | `#F5F6F8` | Başlıklar, gövde, aktif başlıklar |
| `textSecondary` | `#8B90A0` | Alt başlıklar, zaman/grup bilgisi, veri yok etiketi |
| `passiveIcon` | `#C9CCD6` | `GlassTabBar` pasif sekme ikonları |
| `accent` / `onAccent` | `#C8F53C` / `#0E0F13` | Tek vurgu, metrik değeri, `+` butonu, aktif kenar/ikon |
| `accentPillBg` | `#C8F53C` %16 (`0x29C8F53C`) | Aktif tab ve seçili chip dolgu kapsülü |
| `accentGradientStart → End` | `#C8F53C → #2DE2C5` | Seri halkaları (`TallyAvatar`) ve Dynamic Island vurgu (`C8F53C`) |

---

## 3. Tipografi ve Şekil (`TallyTypography`, `TallySpacing`, `TallyRadii`)

- **Yazı Tipi:** `Inter` (`assets/fonts/Inter-Variable.ttf`, `w400`–`w800`, sayısal metriklerde `FontFeature.tabularFigures()`).
  - `wordmark`: `24px / 800 (-0.6)`, `display`: `28px / 800 (-0.8)`
  - `sectionTitle`: `18px / 800`, `cardTitle`: `16px / 600`
  - `body`: `15px / 400`, `bodyMedium`: `15px / 500`, `caption`: `13px / 500`, `label`: `12px / 600`
  - `metricHero`: `40px / 800 (-1.5)` lime, `metricCompact`: `24px / 800 (-1.0)` lime
- **Biçim & Yerleşim:**
  - Kart radius `24` (`TallyRadii.card`), inner `16`, sheet üst radius `28`, pill `999`.
  - Ekran yan padding `20` (`screenH`), kart iç padding `16` (`md`), kartlar arası boşluk `12` (`cardGap`), dokunma hedefleri minimum `44–48dp`.
  - Kaydırılabilir tüm ana içeriklerde yüzen bar altı kaydırma payı: `scrollBottomClearance = 112px`.

---

## 4. Yüzen Cam Tab Bar (`GlassTabBar`) ve Ortak Bileşenler

`lib/core/components/tally_components.dart` altında 10 çekirdek bileşen:
1. `AppCard` (`radius 24`, `1px border`, opsiyonel `elevated`/`highlighted`)
2. `PrimaryButton` & `SecondaryButton` (tam pill `999`, `0.97` basma animasyonu `160–220ms`)
3. `TallyChip` (seçili/kilitli `"Private"` / `"Pro"` rozet destekli, satır içi taşma korumalı)
4. `TallyAvatar` (gradient baş harf + opsiyonel `#C8F53C → #2DE2C5` seri halkası)
5. `MetricText` (`40px/800 -1.5` lime + tabular unit)
6. `SectionHeader`
7. `FeedCard` (avatar, isim + ne yaptı, zaman · grup/bugün, `MetricText`, seri çipi, reaksiyon ve hızlı aksiyonlar)
8. `EmptyState` (tek `"Arkadaş davet et"` / `"Invite friends"` CTA + yatay kaydırılan, her biri takip türüne özel stroke ikonlu şablon çipleri; ayrı Groups kartı yok)
9. `GlassTabBar`: 4 eşit sekme kapsülü (`Expanded`, `height 60`, `side 20`, sıfır `BackdropFilter` — gradient yarı opak dolgu `#232630→#1A1D24` %95 + `#FFFFFF` %12 border + `0/8/20` tek hafif gölge + `RepaintBoundary`; `highContrast`/düşük RAM modunda opak `#1B1D25`) ve sağda ayrık **`60×60` lime `+` FAB** (`gap 12`, `#C8F53C` %30 `0/6/14` gölge). Yuvalar: **Feed (`house`)**, **Groups (`users`)**, **Stats (`bar-chart`)**, **Profile (`28px` nötr avatar)**. Sabit **`52×36`** beyaz %10 aktif gösterge, yalnızca ikon/avatar (etiket yok, `Tooltip` + `Semantics` korunur), platforma duyarlı alt boşluk (sıfır inset `16`, Face ID iOS `safe - 12 = 22`, Android gesture `12`, Android 3-tuşlu `safe + 8`), klavyede otomatik gizlenir.
10. `showTallyBottomSheet` (`TallyRadii.sheetTopRadius`, tutma çubuğu ve klavye inset uyumu).
11. `TallyResponsiveGrid` (`minTileWidth: 150` ile dar/geniş ve katlanabilir ekranlarda otomatik sütun yerleşimi).

---

## 5. Cihaz Uyumluluğu, Safe Area ve 5-Cihaz Test Matrisi

Tüm platformlarda aynı görsel kaliteyi korumak için 8 dayanıklılık kuralı uygulanmıştır:

1. **Safe Area ve Edge-to-Edge:** `GlassTabBar`, alt boşluğu platforma göre konumlar (sıfır inset `16pt`, Face ID iOS `safe - 12 = 22pt`, Android gesture `safe - 12 = 12dp`, Android 3-tuşlu `safe + 8 = 56dp`). Android 15 edge-to-edge desteği `MainActivity.kt` (`WindowCompat.setDecorFitsSystemWindows(window, false)`) ve şeffaf sistem çubuğu (`SystemUiMode.edgeToEdge`, açık ikon parlaklığı) ile sağlanır.
2. **Sıfır `saveLayer` / `BackdropFilter` Kaldırma & Yüksek Kontrast Fallback:** Raster thread dar boğazını önlemek için `GlassTabBar`'da `BackdropFilter` ve `blurRadius > 24` gölgeler tamamen kaldırıldı; cam hissi gradient yarı opak dolgu + `1px` border + `RepaintBoundary` ile verilir. iOS `highContrast` ve Android düşük RAM (`ActivityManager.isLowRamDevice` veya `totalMem <= 3.5 GB`, `dev.tallyapp.tally/device_capabilities` MethodChannel) koşullarında opak `#1B1D25` (`glassFallbackSurface`) + `borderGlass` kullanılır.
3. **Font Ölçeği ve Dinamik Yükseklik:** `_tallyMaterialApp` sistem yazı ölçeğini `MediaQuery.withClampedTextScaling(minScaleFactor: 1.0, maxScaleFactor: 1.3)` ile sınırlar. Kart, chip ve tab bar'larda sabit yükseklik yerine `minHeight` kullanılır; `Inter-Variable.ttf` uygulama paketine gömülüdür.
4. **Ekran Genişliği ve Tablet Sınırı:** Yan padding `20` sabittir; istatistik/grafik ızgaraları `TallyResponsiveGrid(minTileWidth: 150)` kullanır. Tablet ve katlanabilir cihazlarda içerik `contentMaxWidth = 560` ile ortalanır.
5. **Metin Taşması Koruması:** Ekip halkaları, `FeedCard`, grup başlıkları, üye adları, bildirimler ve profil adlarında uzun Türkçe metinler (`"Ayşe Nur Karadeniz ..."`) için `maxLines` + `TextOverflow.ellipsis` uygulanır.
6. **Platform Davranışı, Haptic ve Klavye:** Scroll physics ve geri jesti platformun kendi doğal davranışında kalır; `TallyHaptics` sekme geçişi, kayıt ekleme ve emoji reaksiyonunda platform titreşimini tetikler (desteklemeyen Android cihazlarda sessiz atlar). Klavye açıkken `GlassTabBar` gizlenir.
7. **Performans ve Reduce Motion:** Ana akış lazy `CustomScrollView` (`SliverList.builder`) kullanır; avatar ve seri gradient'leri statik olarak önbelleklenir (`streakGradient`, `cachedAvatarGradientFor`). Sistem `disableAnimations` açıksa basma animasyonu scale yerine `AnimatedOpacity` fade'e düşer.
8. **5-Cihaz Golden CI Matrisi (`app/test/device_matrix_golden_test.dart`):**
   - `device_iphone_se`: `375x667`, iOS, `SafeArea 0`, ölçek `1.0`
   - `device_iphone_17_pro_max`: `440x956`, iOS, `top 59 / bottom 34`, ölçek `1.0`
   - `device_android_360x640`: `360x640`, Android, `top 24 / bottom 0`, ölçek `1.0`
   - `device_android_412x915_gesture`: `412x915`, Android gesture, `top 32 / bottom 24`, ölçek `1.0`
   - `device_android_3button_130`: `360x640`, Android 3-tuşlu (`top 24 / bottom 48`), yazı ölçeği `%130` (`1.3`)

# Tally tasarım sistemi (v3.0 — Dark-first Lime)

**Durum:** Üretim arayüzü v3.0 uygulandı (`130/130` Flutter testi ve 5-cihaz golden matrisi yerel doğrulamalı; fiziksel cihaz denetimi açık). Yerel Flutter ekranları TR/EN arayüzle çalışır; Light mod semantik token adlarıyla ileriki sürüme ertelenmiştir (`KD-17`). Yetkili kaynaklar: [Kök Tasarım Belgesi](../../DESIGN.md) · [Tokenlar](../../app/lib/core/design/tally_tokens.dart) · [Ortak Bileşenler](../../app/lib/core/components/tally_components.dart) · [Tema](../../app/lib/app_theme.dart) · [Ekran Sözleşmeleri](screen-specifications.md).

## Renk tokenları (`TallyTokens` — Dark-first + WCAG AA >= 4.5:1)

Her değer opak sRGB hex veya açık alfa değeridir. Flutter'da `TallyTokens` + `TallySemanticColors` (`ThemeExtension`) üzerinden dağıtılır; `app/lib/` içinde `tally_tokens.dart` dışında gömülü hex veya `fontSize:` bırakılmaz. Tek vurgu kuralı gereği yalnızca `#C8F53C` lime vurgu ve avatar/seri halkalarında gradient kullanılır.

| Token | Değer | Kullanım |
|---|---|---|
| `bg` | `#0E0F13` | Ana uygulama zemini |
| `surface` | `#171920` | Kart (`AppCard`), alt çarşaf (`showTallyBottomSheet`) yüzeyi |
| `surface2` | `#21242D` | İkincil buton, chip, grafik/heatmap sıfır hücresi |
| `tabBarGradTop / Bottom` | `#232630` %95 → `#1A1D24` %95 | `GlassTabBar` blur'suz yarı opak gradient yüzeyi |
| `tabBarBorder` | `#FFFFFF` %12 (`0x1FFFFFFF`) | `GlassTabBar` ince kenarlık |
| `tabActivePillBg` | `#FFFFFF` %10 (`0x1AFFFFFF`) | `52×36` sabit aktif sekme kapsülü |
| `tabBarShadow` | `#000000` %35 (`0x59000000`) | `GlassTabBar` tek hafif gölge (`0 / 8 / 20`) |
| `fabShadow` | `#C8F53C` %30 (`0x4DC8F53C`) | Ayrık `60×60` lime `+` FAB gölgesi (`0 / 6 / 14`) |
| `avatarNeutralBg` | `#2A2E39` | Profil sekmesi `28×28` nötr dairesi |
| `glassFallbackSurface` | `#1B1D25` | Düşük RAM (`<= 3.5 GB`) Android ve iOS `highContrast` modlarında `GlassTabBar` opak yüzeyi |
| `textPrimary` | `#F5F6F8` | Başlıklar, gövde, aktif metinler |
| `textSecondary` | `#8B90A0` | Alt başlıklar, zaman/grup bilgisi, `no_data` etiketi |
| `passiveIcon` | `#C9CCD6` | `GlassTabBar` pasif sekme ikonları |
| `accent` / `onAccent` | `#C8F53C` / `#0E0F13` | Tek lime vurgu, metrik değeri, `+` butonu, aktif kenar/ikon |
| `accentPillBg` | `#C8F53C` %16 (`0x29C8F53C`) | Aktif tab ve seçili chip kapsül dolgusu |
| `accentGradient` | `#C8F53C → #2DE2C5` | Seri halkaları (`TallyAvatar`) ve Dynamic Island vurgusu |
| `success` / `successSurface` | `#2DE2C5` / `#132A27` | Tamamlandı / onay semantiği |
| `warning` / `warningSurface` | `#F5C451` / `#2B2412` | Bekleyen senkron / dikkat durumu |
| `danger` / `dangerSurface` | `#FF7A7A` / `#2D181B` | Hata, silme, kritik banner |
| `info` / `infoSurface` | `#7CC4FF` / `#152536` | Bilgilendirme, dışa aktarma durumu |
| `scrim` | `#0E0F13` %72 (`0xB80E0F13`) | Modal arka planı |

Tüm metin/zemin ve vurgu/zemin çiftleri WCAG AA (`>= 4.5:1`) eşiğine göre [`ui_quality_audit_test.dart`](../../app/test/ui_quality_audit_test.dart) içinde otomatik doğrulanır.

## Tipografi, ölçüler, uyumluluk ve hareket

- **Yazı tipi ve ölçek:** Gömülü `Inter` (`app/assets/fonts/Inter-Variable.ttf`, ağırlık `400–800`, sayısal hücrelerde `FontFeature.tabularFigures()`). `_tallyMaterialApp` sistem yazı ölçeğini `MediaQuery.withClampedTextScaling(minScaleFactor: 1.0, maxScaleFactor: 1.3)` ile sınırlar.
  - `wordmark`: `24 / 800 (-0.6)`, `display`: `28 / 800 (-0.8)`, `sectionTitle`: `18 / 800`, `cardTitle`: `16 / 600`
  - `body`: `15 / 400`, `bodyMedium`: `15 / 500`, `caption`: `13 / 500`, `label`: `12 / 600`, `metricHero`: `40 / 800 (-1.5)` lime, `metricCompact`: `24 / 800 (-1.0)`
- **Boşluk ve ekran geometrisi:** `screenH = 20`, `cardGap = 12`, kart iç padding `16`, kart köşesi `24`, iç radius `16`, sheet üst radius `28`, pill `999`. Tablet ve katlanabilirlerde içerik `contentMaxWidth = 560` ile ortalanır; ızgaralar `TallyResponsiveGrid(minTileWidth: 150)` kullanır; kaydırma alanı tab bar altı için `112px` pay bırakır.
- **Dokunma hedefi ve taşma:** Tüm etkileşimli butonlar ve etkileşimli `TallyChip` öğeleri minimum `44 × 44` (`touchMin`) / Android `48 × 48` (`kMinInteractiveDimension`) hedeflerine uyar; sabit kart/chip yüksekliği yerine `minHeight` kullanılır. Uzun Türkçe adlar ve etiketler `maxLines` + `TextOverflow.ellipsis` ile korunur.
- **Platform, performans ve hareket:** Android 15 edge-to-edge `MainActivity.kt` (`WindowCompat.setDecorFitsSystemWindows(window, false)`) ve şeffaf çubuk stiliyle açılır; ana akış lazy `CustomScrollView` (`SliverList.builder`) ve statik önbellekli gradient'ler kullanır; basma ölçeği (`0.97`, `160–220 ms`) sistem `disableAnimations` açıkken `AnimatedOpacity` fade'e düşer; `TallyHaptics` sekme, kayıt ve reaksiyonlarda titreşim tetikler (desteklemeyen Android'de sessiz atlar).

## Durum ve etkileşim sözleşmesi

| Durum | Görsel ve semantik | Eylem |
|---|---|---|
| İlk yükleme | Saklanan veri yoksa `TallySkeleton` ve tek yükleniyor duyurusu | Sonuç hazır olunca odak aynı bölgede kalır |
| Arka plan yenileme | Yetkisi sürmekte olan yerel içerik ve küçük durum etiketi | Yerel eylemler kullanılabilir |
| Boş | Açıklama ve tek birincil sonraki adım | Yetkili eylem yoksa salt açıklama |
| Çevrimdışı / yerelde kaydedildi | `StateBanner(kind: offline)` + warning semantiği: “Bu cihazda kaydedildi. Senkron bekliyor.” | Yerel kayıt düzenlenebilir. Ağ gerektiren eylem gerekçesi açıklanır |
| Sunucuya ulaştı | Onay ikonu, `success`, bir kez duyuru | Onaydan önce “Paylaşıldı” etiketi gösterilmez |
| Kurtarılabilir hata | Uyarı ikonu, `danger`, neden ve eylem | Form korunur. Yeniden dene aynı yazımı çoğaltmaz |
| Çakışma | Çakışma başlığı, sunucudaki son sürüm, izinli yerel taslak | Son sürüme göre tekrar düzenle veya taslağı bırak |
| Yetki kaybı / içerik yok | Genel erişilemiyor metni, ayrıntıları temizle | Güvenli üst rotaya dön |
| Devre dışı / salt okunur | İlkinde devre dışı durumu, ikincisinde “Salt okunur” etiketi | Yakındaki metin kısıtın nedenini açıklar |

## Bileşen sözleşmeleri (`tally_components.dart` — 11 çekirdek bileşen)

| Bileşen | Rol ve davranış | Semantik, uyumluluk ve kabul |
|---|---|---|
| `GlassTabBar` | 4 eşit `Expanded` sekme kapsülü (`height 60`, `side 20`, sıfır `BackdropFilter`) + sağda ayrık **`60×60` lime `+` FAB** (`gap 12`). Yuvalar: `Feed` (`home`), `Groups` (`group`), `Stats` (`bar_chart`), `Profile` (`28px` nötr avatar). | Sabit `52×36` beyaz %10 aktif gösterge, etiket yok, `Tooltip` + `Semantics` + tam yuva dokunma alanı (`~70×60`), `RepaintBoundary` sarılı. Alt boşluk `16pt` / iOS `22pt` / Android gesture `12dp` / Android 3-tuş `56dp`; klavyede gizlenir. |
| `AppCard` | Köşe `24`, `1px border`, opsiyonel yükseltilmiş/vurgulu yüzey. | Sabit yükseklik yok, `fill` genişlik (`maxWidth 560` içi). |
| `PrimaryButton` / `SecondaryButton` | Tam pill (`999`), basma ölçeği `0.97` / Reduce Motion fade. | Minimum `>= 44–48dp` dokunma alanı, çift gönderim koruması, tek satır taşma koruması. |
| `TallyChip` | Seçili, `"Private"` / `"Pro"` rozetli veya filtre çipleri. | Etkileşimli olduğunda `48 × 48` sarılı hit hedefi; görsel pill kompakt kalabilir. |
| `TallyAvatar` | Baş harfli statik gradient disk + opsiyonel `#C8F53C → #2DE2C5` seri halkası. | Gradient'ler statik önbellekli (`cachedAvatarGradientFor`). |
| `MetricText` | `40 / 800` veya `24 / 800` lime sayı + tabular birim. | Değer ve birim birlikte erişilebilir etiketlenir; `no_data` sıfırla karışmaz. |
| `FeedCard` | Ekip/takip akışı kartı (avatar, başlık, zaman · grup, `MetricText`, seri rozeti, hızlı `+1` / reaksiyon). | Uzun adlarda `maxLines` + `ellipsis`; `CustomScrollView` `SliverList.builder` içinde tembel çizilir. |
| `EmptyState` | İlk açılışta tek `"Arkadaş davet et"` / `"Invite friends"` CTA + yatay şablon çipleri. | Her şablon takip türüne özel ikon kullanır; ayrı `Groups` kartı eklenmez. |
| `SectionHeader` | Bölüm başlığı ve opsiyonel sağ eylem. | Semantik başlık hiyerarşisi korunur. |
| `showTallyBottomSheet` | Köşe `28` üst radius, tutma çubuğu ve klavye inset uyumu. | Odak modal içinde tutulur; kapanışta önceki odağa döner. |
| `TallyResponsiveGrid` | İstatistik/özet ızgaraları (`minTileWidth: 150`). | `360px` dar ekrandan `560px+` tablete kadar otomatik sütun hesaplar. |

## Dil, doğrulama matrisi ve kabul

Çeviriler Flutter ARB ile `tr/en` tutulur (`lib/l10n/`). API mesaj anahtarı arayüz anahtarına eşlenir; kullanıcı adları olduğu gibi korunur. Hata metinleri kısa neden ve yapılabilir eylemi birlikte sunar.

- **5-Cihaz Golden CI Matrisi ([`device_matrix_golden_test.dart`](../../app/test/device_matrix_golden_test.dart)):** `iPhone SE` (`375×667`), `iPhone 17 Pro Max` (`440×956`, `top 59 / bottom 34`), `Android 360×640`, `Android 412×915 gesture` (`top 32 / bottom 24`) ve `Android 3-tuşlu + %130 yazı` (`360×640`, `bottom 48`, `"Ayşe Nur Karadeniz"`).
- **Widget & erişilebilirlik denetimi ([`ui_quality_audit_test.dart`](../../app/test/ui_quality_audit_test.dart), [`timer_ui_test.dart`](../../app/test/timer_ui_test.dart)):** `androidTapTargetGuideline`, `iOSTapTargetGuideline`, `labeledTapTargetGuideline`, `textContrastGuideline`, opak blur fallback, `1.0–1.3` ölçek kırpma, klavye tab bar gizleme, Reduce Motion fade, `560dp` tablet sınırı ve platforma duyarlı alt boşluk testleri yerelde geçti. Fiziksel VoiceOver/TalkBack ve gerçek cihaz metrikleri `GAP-C03` kapsamındadır.

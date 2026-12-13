# UX Tasarım İlkeleri

1. **Yazı-önce arayüz.** Tipografi ve boşlukla hiyerarşi; kart-içi-kart ve dekoratif gradyan yok. Tek vurgu rengi, tema başına yüzey/metin tokenları (açık + koyu).
2. **Önizlemeli şablonlar.** "Boş tracker" varsayılan değil; şablon seçimi görsel önizlemeli ve **tek ekranda** düzenlenir.
3. **Giriş ≤5 sn.** Son değerler hatırlanır, sayısal klavye, adımlayıcı (+/−), yaygın değerler için çipler (15/30/60 dk).
4. **Hedef sessizce yardım eder.** Hedef yoksa halka yok; hedefle birlikte tek satır ilerleme.
5. **Rekabet seçmeli.** Sıralama sekmesi yalnızca açıksa görünür; "kendi hızında" varsayılan. Hassas alanlarda sıralama bulunmaz.
6. **Kaynak şeffaflığı.** Manuel / zamanlayıcı / cihaz rozeti her kayıtta ve sıralamada.
7. **Boş durum bir eylemdir.** Her boş ekranda tek net sonraki adım.
8. **Hata dili insancadır.** Neden + ne yapılır + yeniden dene; kayıt asla kaybolmaz.
9. **Erişilebilirlik:** dinamik tip, 44pt hedef, AA kontrast, hareketi azalt desteği, TR/EN.
10. **Hız:** İskelet ekran, yerel veriden anında çizim; ağ beklenmez.

## Anti-kalıplar (yasak)
Aşırı rozet/konfeti, her ekranda kart ızgarası, "streak kaybettin" baskısı, hassas sağlık verisinde sıralama, karanlık desenli abonelik duvarı.

## Wireframe notları (düşük detay)
```
BUGÜN                          ┌ KAYIT (bottom sheet) ───────┐
──────────────────────         │ Ders süresi          [▾]    │
Ders süresi     2s 30dk  ◔60%  │  [ 1 s ][ 30 dk ]  [⏱]      │
Çözülen soru       45          │ Soru sayısı  [ −  45  + ]    │
Spor              ✓            │ Paylaş: (Grup A)(Grup B)(+)  │
──────────────────────         │ [ Kaydet ]                   │
Seri: 12 gün                   └──────────────────────────────┘
[ Bugün | Gruplar | + | İstatistik | Ben ]

GRUP DETAY: [Akış | Tracker'lar | Sıralama* | Üyeler]    (*opsiyonel)
Haftalık toplam 38 s 20 dk (hedef 100 s)  ▓▓▓░░░
Elif 9s10 · Mert 8s40 · Ali 7s…  (sıralama kapalıysa alfabetik/yeni)
```

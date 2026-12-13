# Ürün analitiği olay kayıt defteri

**Durum:** Üretim önerisi. Sağlayıcı, toplama dayanağı/tercihi, saklama ve bölge onayı Alpha öncesi kayıtlı karar gerektirir. Ürün analitiği, operasyon logu ve güvenlik denetimi ayrı veri yollarıdır. [Operasyon sözleşmesi](operations-runbook.md) · [MVP kapsamı ve pilot ölçütü](../../project-planning/05-development/mvp-scope.md)

## Zarf ve teslim

`schema_version` başlangıç `1`, `event_name` kayıtlı enum, `event_id` rastgele ve yalnızca tekrar teslimi tekilleştirmek için, `occurred_hour_utc` UTC saate yuvarlanmış, `environment` dev/staging/prod, `platform` ios/android, `build` ve `channel` internal/closed/public. `properties` kapalı şema. İzinli olmayan alan/enum düzeyinde olay reddedilir ve yalnızca hata sayacı üretir. Kapanan sürüm yeniden yorumlanmaz. Şema değişimleri yeni olay sürümüyle ve etkinlik defteri PR incelemesiyle açılır.

Kullanıcı/hesap/kurulum/cihaz/grup/takip/kayıt kimliği, IP, kesin konum, serbest metin, sağlık verisi, ölçüm değeri, başlık, e-posta, token, URL, ekran görüntüsü ve session replay ürün analitiği yoluna girmez. Bir girişimin yinelenen gönderimleri aynı rastgele `event_id` ile gider. Uygulama yerelde en çok 24 saat ölçüm kuyruğu tutar, süre dolunca siler, analitik tercihi geri çekildiğinde kuyruk temizlenir. Ana işlem analitik teslimden bağımsızdır. Sunucu olayları geçerli tercihe göre üretilir. Ham saklama 30 gün, toplu 90 gün öneri. Küçük dilimler paylaşılan panolarda baskılanır (asgari 10 gözlem). Dışa aktarma ve iptal işlemlerinin yasal denetim kapsamı ayrı değerlendirilir.

## Olaylar

`outcome` yalnızca satırda belirtilen enum değerlerini alır. Her olay iş anlamında bir kez, belirtilen geçişte çıkar. Ekran rotası ve yardımcı ekran kimliklerinin yerine aşağıdaki kapalı bağlamlar kullanılır.

| Olay adı | Kaynak ve tetik | İzinli özellikler | Metrik / sahibi |
|---|---|---|---|
| `onboarding_completed` | İstemci, ilk başlama/atlama kararı | `path: finished/skipped` | Başlangıç akışı, ürün |
| `sign_in_completed` | İstemci, giriş denemesinin terminal sonucu | `method: apple/google/email_otp`, `outcome: success/cancel/invalid/technical_error` | Giriş tamamlanma, auth |
| `tracker_created` | Birincil kayıt yolu, ilk başarılı kabul | `origin: template/custom`, `scope: personal/group` | Takip oluşturma, ürün |
| `first_entry_completed` | İlk yerel commit, hesap bazlı yerel ilk kayıt durumu başına bir kez; ilk kayıt daha eskiyse sessiz | `elapsed_bucket: lt30s/30_59s/60_89s/90_119s/120s_plus/unknown` | F1 ilk kayıt süresi, ürün |
| `entry_saved_locally` | İstemci, benzersiz yerel commit | `method: manual/timer`, `surface: today/tracker/global_add`, `ui_elapsed_bucket: lt5s/5_9s/10s_plus/unknown`, `offline: bool` | F2 hızlı kayıt ve offline kullanım, ürün |
| `entry_sync_finished` | Sunucu, benzersiz senkron işleminin iş sonucu; batch tekrarından yeniden çıkmaz | `outcome: ack/conflict/rejected` | Sync ürün davranışı, teknik sahip. Teknik hatalar runtime metriğinde |
| `entry_sharing_finished` | Sunucu, ilk kesin paylaşım/geri alma sonucu | `action: share/unshare`, `target_count_bucket: one/two/three_plus`, `outcome: success/rejected` | F3 yansıtma, ürün |
| `group_created` | Sunucu, grup oluştuğunda | Özellik yok | Grup kurulumu, ürün |
| `group_join_finished` | Sunucu, benzersiz katılım denemesinin terminal sonucu | `outcome: success/unavailable/rate_limited` | F5 davet dönüşümü, ürün |
| `group_left` | Sunucu, üyelik ayrılık işlemi tamamlandığında | `contributions: kept/removed` | F6 katkı tercihi, ürün |
| `goal_created` | Birincil kayıt yolu, oluşturma kabul edildiğinde | `scope: personal/group` | Hedef kullanımı, ürün |
| `statistics_viewed` | İstemci, gerçek verili görünüm ilk açıldığında veya dönem değiştiğinde | `period: day/week/month`, `surface: overview/tracker` | Dönem kullanımı, ürün |
| `leaderboard_viewed` | İstemci, izinli ve veri olan sonuç ilk açıldığında | `criterion: total/frequency/consistency` | Seçmeli rekabet, ürün |
| `notification_preference_observed` | İstemci, sistem genel push izni sonucunu ilk okuyuşta veya değişiklikte | `preference: enabled/disabled` | Push izin oranı, ürün |
| `export_job_finished` | Sunucu, tekil iş terminal durumunda | `outcome: ready/technical_error` | F7 gizlilik akışı kalitesi, veri |
| `account_deletion_finished` | Sunucu, tekil iş terminal durumunda, kimliksiz sayaç | `outcome: complete/technical_error` | Gizlilik akışı kalitesi, veri |
| `report_submitted` | Sunucu, tekil vaka oluştuğunda | `target_kind: member/entry/group` | Moderasyon kuyruğu giriş hacmi, destek |
| `block_state_changed` | Sunucu, engelleme durumu gerçekten değiştiğinde | `action: block/unblock` | Güvenlik yüzeyi kullanımı, destek |

## Pilot ve performans ölçümü

**4. hafta grup retention hedefi ≥%50.** Ürün analitiği akışı kimlik taşımadığı için pay ve payda, yalnızca birinci taraf yetkili ürün veri katmanında hesaplanır. Taslak pilot tanımı, grup başlangıç penceresinde ilk 7 günde dâhil olmuş aktif üyelerden sabit başlangıç kohortu. Pay, aynı kohorttan grubun saat diliminde 22–28. günler arasında en az bir geçerli kayıt katkısı olan benzersiz üye. Geçerli katkı, grup bağlamına bağlı ve sunucu onaylı kayıt, silinmiş kayıt ve sırf tekrar gönderim sayılmaz. Payda, ürün veri katmanının silme yükümlülükleriyle uyumlu şekilde hesaplanan başlangıç kohortu. Geç katılanlar ayrı toplam, düşen üyeler ve silmeler için pilot protokolünde açık işlem kuralı. Veri sorumlusu kesin tanımı pilot öncesi onaylar.

Hiç veri yok ve ölçüm dışı ayrı gösterilir. Pilot raporu her grubun pay/payda/oranını yetkili alanda, paylaşılabilir özette asgari grup büyüklüğüyle sunar. Ham kullanıcı satırları, UUID ya da grup adı analitik akışına taşınmaz. Ölçümün zaman dilimi, sorgu sürümü, geç teslim toleransı ve çalışma tarihi rapora yazılır. Pilot kararında üç grup için ayrı oranları ve başlangıç kohort tanımını birlikte incele.

**Hız ölçüsü.** İlk kayıt sayacı ilk uygun onboarding başlangıcından ilk yerel commit'e kadar geçen süre, <90 sn medyan hedefi. Hızlı giriş sayacı çarşaf açılışından commit'e, ≤5 sn kullanılabilirlik hedefi. Yerel commit p95 <300 ms, kullanıcı düşünme süresini dışarıda bırakan teknik metrik ve gerçek cihaz kabul testi. Soğuk/ısıtılmış uygulama, çevrimdışı ve dil faktörleri cihaz raporunda kaydedilir.

**Kabul.** Staging'de sentetik projede olay başına bir olumlu, bir yinelenen gönderim, bir reddedilen alan/enum testi. Analitik kapalı, tercih geri çekilmiş, çevrimdışı süre dolmuş ve live hata durumlarını dene. Örnek raporda retention ve hız paydalarını bilinen sentetik veriye karşı doğrula. Yönetim paneli öncesinde pano erişimlerini MVP'deki mevcut rol kısıtlı operasyon yolu üzerinden kontrol et.

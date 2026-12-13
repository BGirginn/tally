# Veri yaşam döngüsü, rıza ve kaynak izinleri

**10 Aralık 2026 · Ekip içi öneri.** Yerel prototip ile hesaplı sürüm ayrı değerlendirilir. Aşağıdaki süreler, imha işlem kayıtları için belirtilen yasal süre dışında, ürün hedefleridir. Sağlayıcının gerçek politikası ve hukuki yükümlülükler doğrulanmadan kamuya vaat edilmez. [Kaynak ve yayın koşulları](kaynak-ve-yayin-kosullari.md)

## Saklama, erişim ve silme

| Veri | Saklama başlangıcı ve önerilen süre | Silme ve kanıt |
|---|---|---|
| Yerel tracker, giriş, hedef | Kullanıcı silene, uygulama verileri veya ilgili tarayıcı site verisi temizlenene kadar. İşletim sistemi yedeği davranışı doğrulanır. | İstemcide kayıt silme ve sürüme özel toplu temizleme talimatı. Tarayıcı depolaması ve yedekten dönüş ayrı test edilir. |
| Hesap, normal manuel kayıt, hedef | Hizmet amacı sürdükçe. Hesap silme doğrulanınca erişim ve senkronizasyon hemen kapanır. Aktif kopyaların silinmesi için önerilen üst sınır 30 gün. | Auth/DB/Storage/indeks, cihaz senkron kuyruğu, bildirim, grup kopyası, kullanıcı içeriği ve sıralama türevini kapsayan idempotent iş. Token ve dışa aktarım URL’leri iptal edilir. Kullanıcıya tamamlanma bildirilir. |
| Grup paylaşımları ve türevler | Kullanıcı paylaşımı kaldırana, kaynak silinene veya erişim hakkı sona erene kadar. Paylaşım kaldırılınca görünürlük hemen kapanır. | Özetleri yeniden hesapla. Diğer üyelerin daha önce cihazlarına aldıkları kopyalara ilişkin ürün sınırlarını açıkla. Yetkisi sona eren çevrimdışı cihazın yeniden bağlantısında silme/erişim engeli uygula. |
| Davet ve dışa aktarım | Kullanılmamış davet hedefi 7 gün veya ilk iptal. İmzalı export bağlantısı ve dosya hedefi 24 saat. | Davet token hash’i, varsayılan tek kullanım, yöneticinin seçtiği izinli üst limit ve iptal. Dışa aktarım yenilemeden önce kimlik doğrulama. Kaynak lisansı sınırlarını kullanıcı hakkı ile uzlaştır, engellenen alanları gerekçelendir. |
| Destek, rapor, operasyon logları | Destek ve olağan raporlar kapanış + 30 gün. İstemci hata/perf logu 14 gün, genel DB ve sunucu logu 7 gün, kısıtlı güvenlik denetimi 90 gün başlangıç hedefi. Güvenlik vakası, yasal imha kayıtları ve hukuki saklama ayrı kapsam. [Operasyon saklama tablosu](../operations/operations-runbook.md). | Payload içinde kayıt değeri, sağlık içeriği, token, davet bağlantısı ve serbest not yer almasın. Moderasyon kanıtına sınırlı rol. Saklama gerekçesi ve erişim denetimi. |
| Yedekler, geri yükleme ve silme işaretleri | Yedekler için en çok 30 gün hedefi sağlayıcı kapasitesiyle sınanır. Senkron silme işareti ve işlem makbuzu için teknik pencere önerisi 90 gün. Asgari tekrar oluşturma engeli daha uzun gerekirse hesabın kapanışı ve meşru amaçla sınırlı tutulur. [Teknik göç modeli](../implementation/02-data-migrations.md). | Yedekten dönüşte silme işlemlerini yeniden uygula ve bunu doğrulayan tatbikat yap. Süresi dolan yedeğin rutin erişimi olmasın. |
| Rıza ispatı, hak başvurusu ve hukuki saklama | Amaç, metin sürümü, zaman, kapsam, kanal ve geri çekme kanıtı için süreyi hukuk ekibi belirler. İmha/yok etme/anonimleştirme işlem kayıtları en az 3 yıl tutulur. | Gerekli en az meta veri. Silme raporunda ham kullanıcı verisi bulunmaz. Saklama zorunluluğu varsa erişim daraltılır, bitiş tarihi ve kapsam kayda alınır. [İmha Yönetmeliği](https://www.kvkk.gov.tr/Icerik/5441/KISISEL-VERILERIN-SILINMESI-YOK-EDILMESI-VEYA-ANONIM-HALE-GETIRILMESI-HAKKINDA-YONETMELIK) |
| Sağlık ve harici OAuth | İlk sürümde kapalı. V1.x önerisi cihaz içi ve mümkünse kalıcı kopyasız. V2 tokenları yalnız yetkili bağlantı süresince, sağlayıcının daha kısa sınırları öncelikli. | Bağlantıyı kesince işleri durdur, yetkiyi sağlayıcıda iptal et, token ve geçici kopyayı sil. Kullanıcıya bir kopyayı saklama seçeneğini yalnız geçerli hukuki şart ve kaynak sözleşmesi elveriyorsa göster. |

KVKK başvurusu ve mağaza hesabı silme kanalı aynı işi kullanabilir, erişim ve yasal süreler ayrı kayda alınır. GDPR uygulanıyorsa normal yanıt süresi bir aydır. Gerekli uzatma ve birinci ay bildirimi m.12(3) uyarınca değerlendirilir. [KVKK Kanunu](https://www.kvkk.gov.tr/Icerik/6649/Personal-Data-Protection-Law) · [GDPR](https://eur-lex.europa.eu/eli/reg/2016/679/oj)

## Aydınlatma, seçimler ve rıza

| An ve amaç | Varsayılan ve ispat | Geri alma veya ret |
|---|---|---|
| İlk açılış ve hesap | Aydınlatma erişilebilir, koşullar kabulü ayrı. Yalnız gereken hesap alanları. Hukuki dayanak envanterde amaç bazında onaylanır. | Hesapsız çekirdek mevcutsa çalışmaya devam eder. Hak başvuru menüsü ve hesap silme kolay bulunur. |
| Özel nitelikli manuel kayıt | İlk hesaplı sürümde normal manuel takip. Hassas veri özelliği değerlendirilirse m.6 şartı, ayrık açıklama ve gerekli olması halinde önceden işaretlenmemiş granüler açık rıza. | Veri işleme durur, tutma gerekçesi kalmayan kopya ve türevler silinir. Sağlık kaydı paylaşılmaz. |
| Cihaz sağlık izni veya OAuth | Kaynak ve veri türüne göre ayrı iste. Hukuki açık rıza gerekiyorsa OS/OAuth ekranından ayrı kayda al. Arka plan, tarihsel erişim ve sunucu aktarımı için ayrı amaç ve gereklilik. | Bağlantıyı kes, platform iznini de nereden kapatabileceğini göster. Erişim iptali, eski kopya silme ve yeniden yetkilendirme ayrı işlemlerdir. |
| Grup ve sıralama | Kayıt veya hedef grup için olumlu seçim, kimlerin veriyi göreceğine dair önizleme. Sıralama kapsamı ve ölçümü açıklanır. | Paylaşımı kaldır, sırayı/özetleri yeniden hesapla. |
| Zorunlu olmayan analitik ve pazarlama | Kapalı. Ancak kullanım kararı, izin, SDK envanteri ve mağaza beyanları tamamlandıktan sonra ayrı seçim. Sağlık içeriği olaylara aktarılmaz. | Amaç bazında geri almayı verme kadar kolay yap. Sağlayıcı işlemlerini durdur ve koşullar oluştuğunda sil. |
| Yaş ve ebeveyn/temsilci | Önerilen ilk hesaplı ürün 18+. Yaş sınırı uygulanırsa en az veriyle yaş bandı beyanı ve yaşa ilişkin bildirim. Tam doğum tarihi veya kimlik kopyası için ayrı gereklilik. | Çocuk hesabı açılması değerlendirilecekse ülke bazında hukuki şartlar ve mağaza kuralı, temsilci doğrulaması, sade çocuk bildirimi, kısıtlı görünürlük, erişim ve silme süreci önce uygulanır. |

Uygulamada üç ayrı kayıt anlamı vardır. Kullanım koşullarına onay sözleşme akışına, aydınlatmanın gösterildiğinin kaydı bildirim akışına, açık rıza ise belirli bir veri amacına aittir. Geri çekme yeni işlemleri durdurur. Önceki işlemlerin hukuka uygunluğu ve yasal süreyle sınırlı saklama ayrıca ele alınır. [KVKK aydınlatma duyurusu](https://www.kvkk.gov.tr/Icerik/6765/AYDINLATMA-YUKUMLULUGUNUN-YERINE-GETIRILMESI-HAKKINDA-KAMUOYU-DUYURUSU) · [GDPR m.7](https://eur-lex.europa.eu/eli/reg/2016/679/oj)

## Varsayılan kaynak izinleri

| Kaynak | Kişisel görünüm | Kalıcı bulut / dışa aktarım | Grup / liderlik |
|---|---|---|---|
| Normal manuel veri | Açık | Yerel sürümde yerel. Hesaplı sürümde onaylı aktarım, erişim ve silme tasarımı sonrası. Kullanıcı için kendi verisi. | Ayrı grup özelliği yayımlanırsa yalnız seçili kayıt/hedef, rol kontrolü ve görünürlük seçimiyle. |
| Özel nitelikli manuel veri | Planlanan özel alan varsayılan kapalı. | Ayrı işleme şartı ve güvenlik incelemesi açılana kadar kapalı. Hak talepleri için kontrollü kanal. | Kapalı. |
| HealthKit | V1.x adayı, minimum salt okuma ile cihazda. | Başlangıçta kapalı. iCloud kişisel sağlık deposu kapalı. | Kapalı, resmî değerlendirme ve hukuki inceleme olmadan açılmaz. |
| Health Connect | V1.x adayı, minimum salt okuma ile cihazda. | Başlangıçta kapalı. Kullanım amacı ve Play erişimi ayrıca değerlendirilecek. | Kapalı. |
| Strava | V2 adayı, sadece yetkilendiren kullanıcı. Geçici önbellek en çok 7 gün ve silme yansıması en geç 48 saat. | Kalıcı depolama kapalı. Hak/erişim talebi için sağlayıcı sözleşmesindeki izinli usul uygulanır. | Kapalı, türev/kopya/özet dahil. |
| Garmin Connect | V2 adayı, Business kabulü ve yazılı kapsam sonrası. Personal yalnız geliştiricinin kendi verisi. | Kapalı. Sağlayıcı sözleşmesi, süre, export ve atıf şartı belli olunca açılabilir. | Kapalı. Sosyal kapsamı ve varsa marka şartını yazılı teyit et. |
| Google Health API | V2 adayı, izinli sağlık işlevi, Restricted erişim ve inceleme sonrası. | Kapalı. Onaylı kullanım, minimum süre, çıkarma ve silme akışı doğrulanır. | Kapalı. Türevler Limited Use kapsamındadır. |
| Belirsiz kaynak ve çoklu köken | Olumlu kişisel kapsam bilinmiyorsa kapalı. | Kapalı. | En kısıtlı köken uygulanır. |

Kaynak kimliği ve izin sürümü içe aktarılan kayıttan özet, birleştirme, sıralama ve export katmanlarına aktarılır. Düzenleme, normalleştirme veya yeniden içe aktarma kaynağı manuel veriye çevirmemeli. Kısıt sunucuda, RLS/DB kuralları ve servis uçlarında uygulanmalı. Paylaşım itirazı veya kaynak kapatma için görünürlük, arama, önbellek, türev ve çevrimdışı senkronu kapsayan test gerekir.

Her adaptörün kartı için ürün sahibi, hukuk ve güvenlik onayı, belge/sürüm/tarih, veri türü, işleme sebebi, sağlayıcı izni, API kapsamı, amaç, alıcı, bölge, azami süre, silme/iptal, talep yöntemi, kota, maliyet, değişiklik takibi ve kapatma geçişi kaydedilir.
